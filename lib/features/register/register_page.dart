import 'package:flutter/material.dart';

import '../../app/app_routes.dart';
import '../../core/api/api_client.dart';
import '../../core/image_pick/image_picker.dart';
import '../../data/models.dart';
import '../../data/session_cache.dart';
import '../../data/zaone_api.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_footer.dart';
import '../../widgets/app_header.dart';
import '../../widgets/generation_progress_bar.dart';
import '../../widgets/responsive.dart';
import '../../widgets/ui_kit.dart';
import '../material/material_form_view.dart';
import '../material/play_scene_card.dart';
import 'register_dialogs.dart';

/// 내 소재 탐색하기 — Figma v4 B1 사진 등록 → B2 소재 입력 → B3 동의 → B4 분석 → B6 장면 생성
///
/// [materialId]가 있으면 등록한 소재로 바로 장면을 만든다 (내 탐색 기록 '이 소재로 다시 탐색').
class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key, this.materialId, this.additionalPrompt});

  final int? materialId;
  final String? additionalPrompt;

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

enum _Step { photos, info, generate }

class _RegisterPageState extends State<RegisterPage> {
  final _photos = <PickedImage>[];
  final _form = MaterialForm();
  MaterialCategories _categories = MaterialCategories.fallback;

  _Step _step = _Step.photos;
  String? _photoError;
  void Function()? _stopDrops;

  // 등록 결과 (사진을 바꾸지 않으면 다시 올리지 않는다)
  final _assetIds = <PickedImage, String>{};
  int? _materialId;

  // 장면 생성 (B6)
  Exploration? _exploration;
  String? _generateError;
  String? _generationRequestKey;
  bool _generating = false;
  final _regenerating = <SceneType>{};

  @override
  void initState() {
    super.initState();
    _stopDrops = listenImageDrops((files) {
      if (_step == _Step.photos) _addPhotos(files);
    });
    ZaoneApi.instance.categories().then((c) {
      if (mounted) setState(() => _categories = c);
    });
    if (widget.materialId != null) {
      _materialId = widget.materialId;
      _step = _Step.generate;
      WidgetsBinding.instance.addPostFrameCallback((_) => _generate());
    }
  }

  @override
  void dispose() {
    _stopDrops?.call();
    super.dispose();
  }

  // ------------------------------------------------------------ B1

  Future<void> _pick() async {
    final files = await pickImages();
    if (!mounted || files.isEmpty) return;
    _addPhotos(files);
  }

  void _addPhotos(List<PickedImage> files) {
    final valid = files.where((f) => f.isValid).toList();
    final room = 5 - _photos.length;
    setState(() {
      _photos.addAll(valid.take(room));
      if (valid.length != files.length) {
        _photoError = 'JPG, PNG 파일만 장당 10MB 이하로 올릴 수 있어요';
      } else if (valid.length > room) {
        _photoError = '사진은 최대 5개까지 등록할 수 있어요';
      } else {
        _photoError = null;
      }
    });
  }

  void _removePhoto(PickedImage p) => setState(() {
    _photos.remove(p);
    _materialId = null;
  });

  // ------------------------------------------------------------ B2 → B3 → B4

  Future<void> _submitInfo() async {
    final agreed = await showAiConsentDialog(context);
    if (!agreed || !mounted) return;

    final api = ZaoneApi.instance;
    final outcome = await showAnalysisDialog(
      context,
      cover: _photos.firstOrNull,
      steps: [
        // 사진 확인 — 게스트 세션 + 사진 업로드
        () async {
          await api.ensureGuestSession();
          for (final p in _photos) {
            _assetIds[p] ??= await api.uploadImage(p);
          }
        },
        // 형태·질감 분석 — 소재 등록
        () async {
          _materialId = await api.registerMaterial([
            for (final p in _photos) _assetIds[p]!,
          ], _form);
          SessionCache.photos[_materialId!] = List.of(_photos);
        },
        // 분석 결과 정리
        () => pause(),
      ],
    );
    if (!mounted) return;
    switch (outcome) {
      case AnalysisOutcome.done:
        setState(() => _step = _Step.generate);
        _generate();
      case AnalysisOutcome.changePhoto:
        setState(() => _step = _Step.photos);
      case AnalysisOutcome.stopped:
        break;
    }
  }

  // ------------------------------------------------------------ B6

  Future<void> _generate({bool resume = false}) async {
    final id = _materialId;
    if (id == null || _generating || _regenerating.isNotEmpty) return;

    setState(() {
      _generating = true;
      _generateError = null;

      // 새 탐색을 시작할 때만 새 요청 키를 생성
      if (!resume) {
        _exploration = null;
        _generationRequestKey =
            '${DateTime.now().microsecondsSinceEpoch}-${identityHashCode(this)}';
      }
    });

    try {
      // 이미 탐색 결과를 받았다면 기존 ID로 상태 조회를 이어서 진행
      final e =
          _exploration ??
          await ZaoneApi.instance.createExploration(
            id,
            additionalPrompt: widget.additionalPrompt,
            requestKey: _generationRequestKey,
          );

      SessionCache.putExploration(e);
      if (!mounted) return;
      setState(() => _exploration = e);

      for (var attempt = 0; attempt < 180 && mounted; attempt++) {
        final current = _exploration;
        if (current == null || !current.isInProgress) break;

        await Future<void>.delayed(const Duration(seconds: 4));
        if (!mounted) return;

        final updated = await ZaoneApi.instance.exploration(e.id);
        SessionCache.putExploration(updated);
        if (!mounted) return;
        setState(() => _exploration = updated);

        if (!updated.isInProgress) break;
      }

      // 조회 대기 시간이 끝나도 같은 탐색을 다시 확인
      if (mounted && _exploration?.isInProgress == true) {
        setState(() {
          _generateError = '생성에 시간이 걸리고 있어요. 상태를 다시 확인해 주세요.';
        });
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _generateError = e.message);

      if (e.code == 'AI_DISABLED' || e.code == 'AI_SERVER_UNAVAILABLE') {
        showAiUnavailableDialog(context);
      }
    } finally {
      if (mounted) {
        setState(() => _generating = false);
        _goToResultIfComplete();
      }
    }
  }

  Future<void> _regenerate(SceneType type) async {
    final e = _exploration;

    if (!mounted ||
        e == null ||
        _generating ||
        _regenerating.isNotEmpty ||
        e.isInProgress)
      return;

    setState(() => _regenerating.add(type));

    try {
      final scene = await ZaoneApi.instance.regenerateScene(e.id, type);
      e.replaceScene(scene);
      SessionCache.putExploration(e);
      if (mounted) setState(() => _exploration = e);
      if (scene.isInProgress) await _pollSceneUntilDone(e.id, type);
    } on ApiException catch (err) {
      if (mounted) showToast(context, err.message);
    } finally {
      if (mounted) {
        setState(() => _regenerating.remove(type));
        _goToResultIfComplete();
      }
    }
  }

  Future<void> _pollSceneUntilDone(int explorationId, SceneType type) async {
    for (var attempt = 0; attempt < 180 && mounted; attempt++) {
      final current = _exploration?.scene(type);
      if (current == null || !current.isInProgress) return;
      await Future<void>.delayed(const Duration(seconds: 4));
      if (!mounted) return;
      final updated = await ZaoneApi.instance.exploration(explorationId);
      SessionCache.putExploration(updated);
      if (!mounted) return;
      setState(() => _exploration = updated);
      if (!updated.isInProgress) return;
    }
  }

  /// 세 장면이 모두 만들어지면 바로 C1 결과 화면으로 넘어간다.
  /// (Figma v4에는 'B6 생성 중' · 'B6-e 일부 실패'만 있고 완료 화면은 없다.
  ///  일부 실패면 B6-e에 머물러 다시 시도하고, 다 채워지면 그때 넘어간다.)
  void _goToResultIfComplete() {
    final e = _exploration;
    if (!mounted ||
        e == null ||
        _generating ||
        _regenerating.isNotEmpty ||
        _generateError != null ||
        e.isInProgress ||
        !e.allSuccess) {
      return;
    }
    Navigator.of(context).pushReplacementNamed(AppRoutes.resultPath('${e.id}'));
  }

  // ------------------------------------------------------------ 화면

  @override
  Widget build(BuildContext context) {
    final showBar = _step != _Step.generate;
    return Scaffold(
      backgroundColor: AppColors.screen,
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const AppHeader(),
                  switch (_step) {
                    _Step.photos => _photoStep(),
                    _Step.info => _infoStep(),
                    _Step.generate => _generateStep(),
                  },
                  if (_step == _Step.generate) const AppFooter(),
                ],
              ),
            ),
          ),
          if (showBar)
            FlowBottomBar(
              showBack: _step == _Step.info,
              onBack: () => setState(() => _step = _Step.photos),
              onNext: switch (_step) {
                _Step.photos =>
                  _photos.isEmpty
                      ? null
                      : () => setState(() => _step = _Step.info),
                _Step.info => _form.isComplete ? _submitInfo : null,
                _Step.generate => null,
              },
            ),
        ],
      ),
    );
  }

  EdgeInsets _pagePad(BuildContext context) {
    final pad = Responsive.pagePadding(context);
    return EdgeInsets.fromLTRB(pad, 60, pad, 60);
  }

  Widget _photoStep() {
    final mobile = Responsive.of(context) == ScreenSize.mobile;
    final drop = _DropZone(onPick: _photos.length >= 5 ? null : _pick);
    final slots = _PhotoSlots(
      photos: _photos,
      onRemove: _removePhoto,
      onAdd: _photos.length >= 5 ? null : _pick,
    );
    return PageBody(
      padding: _pagePad(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FlowHeading(
            title: '소재 사진을 올려 주세요',
            subtitleWidget: Text(
              _photoError ??
                  'JPG, PNG 파일 1개 당 10MB를 초과할 수 없으며, 최대 5개까지 등록할 수 있어요',
              style: pretendard(
                15,
                color: _photoError != null ? kError : AppColors.gray800,
              ),
            ),
            step: 0,
          ),
          const SizedBox(height: 50),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: mobile ? 0 : 60),
            child: Responsive.of(context) == ScreenSize.desktop
                // IntrinsicHeight 안에 LayoutBuilder(_PhotoSlots)가 있으면 레이아웃 오류로
                // 데스크톱 폭에서 화면이 안 그려졌다 → 두 상자 모두 최소 높이 400으로 맞춘다.
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: drop),
                      const SizedBox(width: 40),
                      Expanded(child: slots),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [drop, const SizedBox(height: 20), slots],
                  ),
          ),
          const SizedBox(height: 14),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: mobile ? 0 : 60),
            child: Align(
              alignment: Alignment.centerLeft,
              child: _ExampleLink(
                onTap: () => showExampleDialog(context, photo: true),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoStep() {
    return PageBody(
      padding: _pagePad(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FlowHeading(
            title: '소재 정보를 입력해 주세요',
            subtitleWidget: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _ExampleLink(
                  onTap: () => showExampleDialog(context, photo: false),
                ),
                Container(
                  width: 1,
                  height: 14,
                  margin: const EdgeInsets.symmetric(horizontal: 10),
                  color: AppColors.gray200,
                ),
                Text(
                  '소재 이름과 기존 쓰임만 꼭 적어 주세요. 나머지는 아는 만큼만 골라 주세요',
                  style: pretendard(15, color: AppColors.gray800),
                ),
              ],
            ),
            step: 1,
          ),
          const SizedBox(height: 40),
          MaterialFormView(
            form: _form,
            categories: _categories,
            editable: true,
            onChanged: () => setState(() {}),
          ),
        ],
      ),
    );
  }

  Widget _generateStep() {
    final e = _exploration;
    final failedTypes = [
      for (final t in SceneType.values)
        if (e != null && !(e.scene(t)?.isSuccess ?? false)) t,
    ];
    final String title;
    final String sub;
    if (e?.status == 'PROCESSING' || e?.status == 'PENDING') {
      title = '놀이 장면을 만들고 있어요';
      sub = 'AI가 소재를 분석하고 있어요. 완료되면 이 화면에 결과가 표시돼요.';
    } else if (_generateError != null) {
      title = '놀이 장면을 만들지 못했어요';
      sub = _generateError!;
    } else if (e != null && failedTypes.isNotEmpty) {
      title = '${failedTypes.map((t) => t.label).join('·')} 장면을 만들지 못했어요';
      sub = '아래에서 다시 시도해 주세요.';
    } else {
      // 생성 중 (다 만들어지면 바로 결과 화면으로 넘어가므로 완료 문구는 없다)
      title = '놀이 장면을 만들고 있어요';
      sub = '탐색·변형·조합 장면을 차례로 생성 중이에요. 조금만 기다려 주세요';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageBody(
          padding: _pagePad(context).copyWith(bottom: 50),
          child: FlowHeading(title: title, subtitle: sub, step: 2),
        ),
        if (_generating ||
            e?.isInProgress == true ||
            _regenerating.isNotEmpty) ...[
          PageBody(
            maxWidth: 1200,
            child: GenerationProgressBar(
              message: 'AI가 소재 정보를 바탕으로 장면을 만들고 있어요. 완료되면 결과가 표시돼요.',
            ),
          ),
          const SizedBox(height: 20),
        ],
        PageBody(
          maxWidth: 1200,
          child: _generateError != null
              ? Padding(
                  padding: const EdgeInsets.only(bottom: 120),
                  child: Wrap(
                    spacing: 12,
                    children: [
                      PillButton(
                        label: '이전',
                        variant: PillVariant.outline,
                        onPressed: widget.materialId != null
                            ? () => Navigator.of(context).maybePop()
                            : () => setState(() => _step = _Step.info),
                      ),
                      PillButton(
                        label: _exploration == null ? '다시 시도' : '상태 다시 확인',
                        onPressed: _generating
                            ? null
                            : () => _generate(resume: true),
                      ),
                    ],
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SceneList(
                      children: [
                        for (final t in SceneType.values)
                          PlaySceneCard(
                            type: t,
                            scene: e?.scene(t),
                            state: e == null || e.scene(t)?.isInProgress == true
                                ? SceneCardState.loading
                                : (e.scene(t)?.isSuccess ?? false)
                                ? SceneCardState.ready
                                : SceneCardState.failed,
                            failMessage: e?.scene(t)?.errorMessage,
                            regenerating: _regenerating.contains(t),
                            onRegenerate:
                                e != null &&
                                    !_generating &&
                                    _regenerating.isEmpty &&
                                    !e.isInProgress &&
                                    !(e.scene(t)?.isSuccess ?? false)
                                ? () => _regenerate(t)
                                : null,
                          ),
                      ],
                    ),
                    const SizedBox(height: 120),
                  ],
                ),
        ),
      ],
    );
  }
}

class _ExampleLink extends StatelessWidget {
  const _ExampleLink({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.help_outline, size: 16, color: AppColors.gray900),
            const SizedBox(width: 4),
            Text('예시보기', style: pretendard(14)),
          ],
        ),
      ),
    );
  }
}

/// 점선 상자 + 안내 + [파일 선택]
class _DropZone extends StatelessWidget {
  const _DropZone({required this.onPick});

  final VoidCallback? onPick;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DashedRect(),
      child: Container(
        constraints: const BoxConstraints(minHeight: 400),
        padding: const EdgeInsets.all(24),
        alignment: Alignment.center,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '첨부할 파일을 여기에 끌어다 놓거나,\n파일 선택 버튼을 눌러 JPG, PNG 파일을 직접 선택해 주세요.',
              textAlign: TextAlign.center,
              style: pretendard(14, color: AppColors.gray600, height: 1.5),
            ),
            const SizedBox(height: 20),
            PillButton(
              label: '파일 선택',
              icon: Icons.file_upload_outlined,
              fontSize: 17,
              onPressed: onPick,
            ),
          ],
        ),
      ),
    );
  }
}

/// 사진 칸 5개 + 개수 (n/5)
class _PhotoSlots extends StatelessWidget {
  const _PhotoSlots({required this.photos, required this.onRemove, this.onAdd});

  final List<PickedImage> photos;
  final ValueChanged<PickedImage> onRemove;

  /// 빈 칸을 누르면 파일 선택
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DashedRect(),
      child: Container(
        constraints: const BoxConstraints(minHeight: 400),
        padding: const EdgeInsets.all(20),
        child: Stack(
          children: [
            LayoutBuilder(
              builder: (context, c) {
                final size = ((c.maxWidth - 2 * 20) / 3)
                    .clamp(60.0, 170.0)
                    .toDouble();
                return Wrap(
                  spacing: 20,
                  runSpacing: 20,
                  children: [
                    for (var i = 0; i < 5; i++)
                      SizedBox(
                        width: size,
                        height: size,
                        child: i < photos.length
                            ? _Thumb(
                                photo: photos[i],
                                onRemove: () => onRemove(photos[i]),
                              )
                            // Figma B1: 빈 칸 #F7F8FA · 테두리 gray/200
                            : MouseRegion(
                                cursor: onAdd != null
                                    ? SystemMouseCursors.click
                                    : MouseCursor.defer,
                                child: GestureDetector(
                                  onTap: onAdd,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF7F8FA),
                                      border: Border.all(
                                        color: AppColors.gray200,
                                      ),
                                      borderRadius: BorderRadius.circular(2),
                                    ),
                                  ),
                                ),
                              ),
                      ),
                  ],
                );
              },
            ),
            Positioned(
              right: 0,
              bottom: 0,
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: '${photos.length}',
                      style: pretendard(18, color: AppColors.gray500),
                    ),
                    TextSpan(
                      text: '/5',
                      style: pretendard(18, weight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Thumb extends StatelessWidget {
  const _Thumb({required this.photo, required this.onRemove});

  final PickedImage photo;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // 원본(최대 10MB)을 그대로 디코딩하지 않고 썸네일 크기로 줄여서 그린다.
        Image.memory(
          photo.bytes,
          fit: BoxFit.cover,
          cacheWidth: 400,
          gaplessPlayback: true,
        ),
        Positioned(
          right: 6,
          top: 6,
          child: Semantics(
            button: true,
            label: '사진 삭제',
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                onTap: onRemove,
                child: Container(
                  width: 24,
                  height: 24,
                  decoration: const BoxDecoration(
                    color: Color(0xCC1A1E22),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.close, size: 14, color: Colors.white),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DashedRect extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.gray200
      ..strokeWidth = 1;
    const dash = 4.0;
    const gap = 4.0;
    void line(Offset a, Offset b) {
      final total = (b - a).distance;
      final dir = (b - a) / total;
      for (var d = 0.0; d < total; d += dash + gap) {
        final end = d + dash > total ? total : d + dash;
        canvas.drawLine(a + dir * d, a + dir * end, paint);
      }
    }

    line(Offset.zero, Offset(size.width, 0));
    line(Offset(size.width, 0), Offset(size.width, size.height));
    line(Offset(size.width, size.height), Offset(0, size.height));
    line(Offset(0, size.height), Offset.zero);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
