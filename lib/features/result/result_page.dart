import 'package:flutter/material.dart';

import '../../app/app_routes.dart';
import '../../core/api/api_client.dart';
import '../../core/image_pick/picked_image.dart';
import '../../data/models.dart';
import '../../data/session_cache.dart';
import '../../data/zaone_api.dart';
import '../../theme/app_colors.dart';
import '../../widgets/login_dialog.dart';
import '../../widgets/generation_progress_bar.dart';
import '../../widgets/page_scaffold.dart';
import '../../widgets/responsive.dart';
import '../../widgets/ui_kit.dart';
import '../auth/auth_state.dart';
import '../material/material_form_view.dart';
import '../material/play_scene_card.dart';
import '../report/report_dialogs.dart';
import 'result_dialogs.dart';

/// Figma v4 `C1 내 소재 탐색 결과` · `C1-1 저장` · `C1-2 저장 실패`
/// · `C2 재탐색` · `C2_b 특정 장면 재탐색` · `C3 PDF` · `C4 자원 문의`
class ResultPage extends StatefulWidget {
  const ResultPage({super.key, required this.explorationId});

  final int explorationId;

  @override
  State<ResultPage> createState() => _ResultPageState();
}

class _ResultPageState extends State<ResultPage> {
  Exploration? _exploration;
  MaterialDetail? _material;
  String? _error;
  bool _saving = false;
  bool _polling = false;

  /// 저장된 탐색에서 장면을 다시 만든 뒤 아직 저장하지 않았는지
  bool _dirty = false;
  bool _reExploring = false;
  final _regenerating = <SceneType>{};

  /// 이 화면에서 다시 만든 장면 (카드 버튼 '다시 만들었어요')
  final _regenerated = <SceneType>{};

  // 재탐색 및 재생성 요청 중복 실행 방지
  bool _generationActionLocked = false;

  // 전체 탐색 또는 개별 장면 생성이 진행 중인지 확인
  bool get _generationInProgress =>
      _reExploring ||
      _regenerating.isNotEmpty ||
      _exploration?.isInProgress == true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final api = ZaoneApi.instance;
      // 저장된 탐색은 서버가 저장한 장면을 기준으로 보여주므로 항상 새로 불러온다.
      // 저장 전 탐색도 캐시가 오래됐으면(이미지 주소 만료) 서버에서 새로 받는다.
      final cached = SessionCache.freshExploration(widget.explorationId);
      Exploration e;
      if (cached != null && !cached.saved) {
        e = cached;
      } else {
        final stale = SessionCache.explorations[widget.explorationId];
        try {
          e = await api.exploration(widget.explorationId);
        } on ApiException {
          // 새로 받지 못하면 들고 있던 결과라도 보여준다.
          if (stale == null || stale.saved) rethrow;
          e = stale;
        }
      }
      SessionCache.putExploration(e);
      final m =
          SessionCache.freshMaterial(e.materialId) ??
          await api.material(e.materialId);
      SessionCache.putMaterial(m);
      if (!mounted) return;
      setState(() {
        _exploration = e;
        _material = m;
      });
      if (e.isInProgress) {
        _pollUntilDone(e.id);
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(
        () => _error = e.status == 404 || e.status == 403 || e.status == 410
            ? '결과를 찾을 수 없어요.\n저장하지 않은 결과는 이 화면을 벗어나면 다시 볼 수 없어요.'
            : e.message,
      );
    }
  }

  List<PickedImage> get _photos =>
      SessionCache.photos[_exploration?.materialId] ??
      _material?.localImages ??
      const [];

  ReportData get _report => ReportData(
    form: _material!.form,
    scenes: _exploration!.scenes,
    companyName: AuthState.instance.name,
    createdAt: _material!.createdAt,
    coverPicked: _photos.firstOrNull,
    coverUrl: _material!.imageUrls.firstOrNull,
    explorationId: _exploration!.id,
  );

  // ------------------------------------------------------------ 동작

  /// 실패한 장면이 남아 있거나 장면을 만드는 중이면 저장할 수 없다.
  String? get _saveBlockedReason {
    final e = _exploration;
    if (e == null) return null;
    if (_regenerating.isNotEmpty ||
        _reExploring ||
        e.status == 'PROCESSING' ||
        e.status == 'PENDING') {
      return '장면을 만드는 중에는 저장할 수 없어요';
    }
    if (!e.allSuccess) return '만들지 못한 장면을 다시 생성한 뒤 저장할 수 있어요';
    return null;
  }

  Future<void> _save() async {
    final e = _exploration!;
    if (_saveBlockedReason != null) return;
    if (!AuthState.instance.isSignedIn) {
      final ok = await showLoginDialog(context);
      if (!ok || !mounted) return;
    }
    setState(() => _saving = true);
    try {
      await ZaoneApi.instance.saveExploration(e.id);
      SessionCache.evictExploration(e.id);
      if (!mounted) return;
      setState(() {
        e.saved = true;
        _dirty = false;
      });
      showToast(
        context,
        '내 탐색 기록에 저장했어요',
        actionLabel: '보러 가기',
        onAction: () => Navigator.of(
          context,
        ).pushNamed(AppRoutes.historyPath('${e.materialId}')),
      );
    } on ApiException catch (err) {
      if (!mounted) return;
      showToast(
        context,
        err.code == 'RESULT_NOT_COMPLETE' ? err.message : '저장하지 못했어요',
        actionLabel: '다시 시도',
        onAction: _save,
        error: true,
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _reExplore() async {
    if (!mounted ||
        _generationActionLocked ||
        _generationInProgress ||
        _exploration == null)
      return;

    // 입력창을 열기 전부터 중복 실행 차단
    _generationActionLocked = true;
    bool navigated = false;

    try {
      final prompt = await showPromptDialog(context);

      if (prompt == null || !mounted || _generationInProgress) return;

      final e = _exploration!;
      setState(() => _reExploring = true);

      final next = await ZaoneApi.instance.createExploration(
        e.materialId,
        additionalPrompt: prompt,
      );

      SessionCache.putExploration(next);

      if (!mounted) return;

      showToast(context, '세 장면을 새로 만들었어요');

      Navigator.of(
        context,
      ).pushReplacementNamed(AppRoutes.resultPath('${next.id}'));

      navigated = true;
    } on ApiException catch (_) {
      if (!mounted) return;

      showToast(
        context,
        '다시 만들지 못했어요. 잠시 후 다시 시도해 주세요',
        actionLabel: '다시 시도',
        onAction: _reExplore,
        error: true,
      );
    } finally {
      // 기존 화면에서 취소하거나 실패한 경우 잠금 해제
      if (mounted && !navigated) {
        setState(() {
          _reExploring = false;
          _generationActionLocked = false;
        });
      }
    }
  }

  Future<void> _regenerate(SceneType type, {String? retryPrompt}) async {
    if (!mounted ||
        _generationActionLocked ||
        _generationInProgress ||
        _exploration == null)
      return;

    _generationActionLocked = true;
    String? prompt;
    var failed = false;

    try {
      // '다시 시도'는 방금 적은 조건 그대로 다시 만든다.
      prompt = retryPrompt ?? await showPromptDialog(context, scene: type);

      if (prompt == null || !mounted || _generationInProgress) return;

      final e = _exploration!;
      setState(() => _regenerating.add(type));

      final scene = await ZaoneApi.instance.regenerateScene(
        e.id,
        type,
        additionalPrompt: prompt,
      );

      e.replaceScene(scene);
      SessionCache.putExploration(e);

      if (!mounted) return;

      setState(() {
        if (e.saved) _dirty = true;
      });

      if (scene.isInProgress) {
        await _pollSceneUntilDone(e.id, type);
      }

      if (!mounted) return;

      if (_exploration?.scene(type)?.isSuccess == true) {
        _regenerated.add(type);
        showToast(
          context,
          e.saved
              ? '[${type.label}] 장면을 다시 생성했어요 · 저장하기를 눌러야 기록에 반영돼요'
              : '입력하신 정보를 바탕으로 [${type.label}] 장면을 다시 생성했어요',
        );
      } else {
        failed = true;
      }
    } on ApiException catch (_) {
      failed = true;
    } finally {
      if (mounted) {
        setState(() {
          _regenerating.remove(type);
          _generationActionLocked = false;
        });
      }
    }

    // Figma `C2_b error 특정 장면 재탐색 실패` — 팝업 [닫기] [다시 시도]
    if (failed && mounted && prompt != null) {
      final retry = await showRegenerateFailedDialog(context);
      if (retry && mounted) await _regenerate(type, retryPrompt: prompt);
    }
  }

  Future<void> _pollUntilDone(int explorationId) async {
    if (_polling) return;
    _polling = true;
    try {
      for (var attempt = 0; attempt < 180 && mounted; attempt++) {
        final current = _exploration;
        if (current == null || !current.isInProgress) break;
        await Future<void>.delayed(const Duration(seconds: 4));
        if (!mounted) return;
        final updated = await ZaoneApi.instance.exploration(
          explorationId,
          latest: true,
        );
        SessionCache.putExploration(updated);
        if (!mounted) return;
        setState(() => _exploration = updated);
        if (!updated.isInProgress) break;
      }
    } on ApiException {
      // Keep the current result visible; the user can refresh to retry polling.
    } finally {
      _polling = false;
    }
  }

  Future<void> _pollSceneUntilDone(int explorationId, SceneType type) async {
    for (var attempt = 0; attempt < 180 && mounted; attempt++) {
      final current = _exploration?.scene(type);
      if (current == null || !current.isInProgress) return;
      await Future<void>.delayed(const Duration(seconds: 4));
      if (!mounted) return;
      final updated = await ZaoneApi.instance.exploration(
        explorationId,
        latest: true,
      );
      SessionCache.putExploration(updated);
      if (!mounted) return;
      setState(() => _exploration = updated);
    }
  }

  DateTime? _lastRefresh;

  /// 서버 이미지 주소(presigned URL)를 새로 받는다 — 이미지가 안 뜨거나 PDF를 만들 때.
  /// 같은 이미지 오류가 여러 번 와도 30초에 한 번만 요청한다.
  Future<void> _refreshUrls() async {
    final e = _exploration;
    final m = _material;
    if (e == null || m == null) return;
    final last = _lastRefresh;
    if (last != null &&
        DateTime.now().difference(last) < const Duration(seconds: 30)) {
      return;
    }
    _lastRefresh = DateTime.now();
    final api = ZaoneApi.instance;
    try {
      final nextM = await api.material(m.id);
      SessionCache.putMaterial(nextM);
      // 다시 만든 장면을 아직 저장하지 않았으면, 서버의 '저장된 장면'으로 덮지 않는다.
      final nextE = _dirty ? null : await api.exploration(e.id);
      if (nextE != null) SessionCache.putExploration(nextE);
      if (!mounted) return;
      setState(() {
        _material = nextM;
        if (nextE != null) _exploration = nextE;
      });
    } on ApiException catch (_) {
      // 새로 받지 못하면 지금 화면을 그대로 둔다 (이미지 자리는 회색으로).
    }
  }

  /// PDF는 새 창에서 이미지를 다시 불러오므로, 만들기 직전에 주소를 새로 받는다.
  Future<void> _openPdf() async {
    final fresh =
        SessionCache.freshExploration(widget.explorationId) != null &&
        SessionCache.freshMaterial(_material!.id) != null;
    if (!fresh) {
      _lastRefresh = null;
      await _refreshUrls();
    }
    if (!mounted) return;
    await showPdfDialog(context, _report);
  }

  // ------------------------------------------------------------ 화면

  @override
  Widget build(BuildContext context) {
    final e = _exploration;
    final m = _material;
    if (e == null || m == null) {
      return PageScaffold(
        body: LoadState(
          message: _error,
          onRetry: _error == null ? null : _load,
        ),
      );
    }
    final mobile = Responsive.of(context) == ScreenSize.mobile;
    return PageScaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageBody(
            padding: EdgeInsets.fromLTRB(
              Responsive.pagePadding(context),
              30,
              Responsive.pagePadding(context),
              0,
            ),
            child: _Notice(saved: e.saved, dirty: _dirty),
          ),
          PageBody(
            padding: EdgeInsets.fromLTRB(
              Responsive.pagePadding(context),
              mobile ? 32 : 50,
              Responsive.pagePadding(context),
              mobile ? 40 : 60,
            ),
            child: _Head(
              material: m,
              photo: _photos.firstOrNull,
              saved: e.saved && !_dirty,
              saving: _saving,
              reExploring: _generationInProgress,
              onReExplore: _reExplore,
              onPdf: _openPdf,
              onSave: (e.saved && !_dirty) || _saveBlockedReason != null
                  ? null
                  : _save,
              saveHint: e.saved && !_dirty ? null : _saveBlockedReason,
              onImageError: _refreshUrls,
              onContact: () => showContactDialog(context),
            ),
          ),
          Container(
            color: AppColors.gray50,
            padding: EdgeInsets.symmetric(vertical: mobile ? 40 : 60),
            child: PageBody(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _SectionTitle('소재 정보', '입력하신 소재 정보입니다.'),
                  const SizedBox(height: 30),
                  MaterialFormView(form: m.form),
                ],
              ),
            ),
          ),
          PageBody(
            padding: EdgeInsets.fromLTRB(
              Responsive.pagePadding(context),
              mobile ? 40 : 60,
              Responsive.pagePadding(context),
              120,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _SectionTitle('놀이 장면', '탐색·변형·조합 3가지 장면'),
                const SizedBox(height: 40),
                if (e.isInProgress ||
                    _regenerating.isNotEmpty ||
                    _reExploring) ...[
                  const GenerationProgressBar(
                    message: 'AI가 장면을 생성하고 있어요. 완료되면 결과가 표시돼요.',
                  ),
                  const SizedBox(height: 24),
                ],
                SceneList(
                  children: [
                    for (final t in SceneType.values)
                      PlaySceneCard(
                        type: t,
                        scene: e.scene(t),
                        state: e.scene(t)?.isInProgress == true
                            ? SceneCardState.loading
                            : (e.scene(t)?.isSuccess ?? false)
                            ? SceneCardState.ready
                            : SceneCardState.failed,
                        failMessage: e.scene(t)?.errorMessage,
                        regenerating: _regenerating.contains(t) || _reExploring,
                        regenerated: _regenerated.contains(t),
                        onRegenerate: _generationInProgress
                            ? null
                            : () => _regenerate(t),
                        onImageError: _refreshUrls,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.saved, this.dirty = false});

  final bool saved;
  final bool dirty;

  @override
  Widget build(BuildContext context) {
    if (dirty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFFFEEF4),
          border: Border.all(color: kError),
          borderRadius: BorderRadius.circular(2),
        ),
        child: Text(
          '다시 만든 장면은 아직 저장되지 않았어요. 저장하기를 눌러야 내 탐색 기록에 반영돼요.',
          style: pretendard(14, color: kError),
        ),
      );
    }
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: saved ? AppColors.gray50 : const Color(0xFFFFEEF4),
        border: Border.all(color: saved ? AppColors.gray100 : kError),
        borderRadius: BorderRadius.circular(2),
      ),
      child: Text(
        saved
            ? '내 탐색 기록에 저장된 결과입니다. 같은 소재로 언제든 새 탐색을 시작할 수 있습니다.'
            : '아직 내 탐색 기록에 저장되지 않았어요. 이 화면을 벗어나면 다시 볼 수 없으니 저장하거나 PDF로 받아 두세요. (보관 기간 90일)',
        style: pretendard(14, color: saved ? AppColors.gray700 : kError),
      ),
    );
  }
}

class _Head extends StatelessWidget {
  const _Head({
    required this.material,
    required this.photo,
    required this.saved,
    required this.saving,
    required this.reExploring,
    required this.onReExplore,
    required this.onPdf,
    required this.onSave,
    required this.onContact,
    this.saveHint,
    this.onImageError,
  });

  final MaterialDetail material;
  final PickedImage? photo;
  final bool saved;
  final bool saving;
  final bool reExploring;
  final VoidCallback onReExplore;
  final VoidCallback onPdf;
  final VoidCallback? onSave;
  final VoidCallback onContact;

  /// 저장 버튼이 꺼진 이유
  final String? saveHint;
  final VoidCallback? onImageError;

  @override
  Widget build(BuildContext context) {
    final mobile = Responsive.of(context) == ScreenSize.mobile;
    final f = material.form;
    final left = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (material.createdAt != null)
          Text(
            '${formatDate(material.createdAt)} 생성',
            style: pretendard(13, color: AppColors.gray500),
          ),
        const SizedBox(height: 8),
        Text(
          f.name,
          style: pretendard(
            mobile ? 28 : 40,
            weight: FontWeight.w700,
            letterSpacing: -0.8,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          f.resolvedDescription,
          style: pretendard(mobile ? 15 : 18, color: AppColors.gray600),
        ),
        SizedBox(height: mobile ? 28 : 64),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            BoxButton(
              label: reExploring ? '만드는 중' : '다시 탐색',
              icon: Icons.refresh,
              onPressed: reExploring ? null : onReExplore,
            ),
            BoxButton(label: 'PDF로 받기', onPressed: onPdf),
            BoxButton(
              label: saved ? '저장 완료' : (saving ? '저장 중' : '저장하기'),
              icon: saved ? Icons.bookmark : Icons.bookmark_border,
              onPressed: saving ? null : onSave,
            ),
          ],
        ),
        if (saveHint != null) ...[
          const SizedBox(height: 8),
          Text(saveHint!, style: pretendard(13, color: AppColors.gray500)),
        ],
        const SizedBox(height: 12),
        SizedBox(
          width: mobile ? double.infinity : 430,
          child: BoxButton(
            label: '자원에 문의하기',
            dark: true,
            expand: true,
            height: 46,
            onPressed: onContact,
          ),
        ),
      ],
    );
    final image = Container(
      decoration: BoxDecoration(border: Border.all(color: AppColors.gray500)),
      child: AspectRatio(
        aspectRatio: 616 / 420,
        child: AnyImage(
          picked: photo,
          url: material.imageUrls.firstOrNull,
          onError: onImageError,
        ),
      ),
    );
    if (Responsive.of(context) != ScreenSize.desktop) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [left, const SizedBox(height: 28), image],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: left),
        const SizedBox(width: 40),
        SizedBox(width: 616, child: image),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title, this.sub);

  final String title;
  final String sub;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: pretendard(28, weight: FontWeight.w700)),
        const SizedBox(height: 10),
        Text(sub, style: pretendard(18, color: AppColors.gray600)),
      ],
    );
  }
}
