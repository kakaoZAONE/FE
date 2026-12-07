import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/app_routes.dart';
import '../../core/api/api_client.dart';
import '../../data/models.dart';
import '../../data/session_cache.dart';
import '../../data/zaone_api.dart';
import '../../theme/app_colors.dart';
import '../../widgets/login_dialog.dart';
import '../../widgets/page_scaffold.dart';
import '../../widgets/responsive.dart';
import '../../widgets/ui_kit.dart';
import '../auth/auth_state.dart';
import '../register/register_dialogs.dart';

/// 소재 대표 사진 (서버 이미지 → 이번 방문에 올린 사진 순)
class _MaterialPhoto extends StatelessWidget {
  const _MaterialPhoto({required this.materialId, this.detail});

  final int materialId;
  final MaterialDetail? detail;

  @override
  Widget build(BuildContext context) {
    final local = SessionCache.photos[materialId]?.firstOrNull;
    if (local != null) return AnyImage(picked: local);
    if (detail != null) {
      return AnyImage(
        url: detail!.imageUrls.firstOrNull,
        picked: detail!.localImages.firstOrNull,
      );
    }
    // 오래된 요청은 이미지 주소가 만료됐을 수 있어 다시 받는다.
    final future = SessionCache.materialFuture(
      materialId,
      () => ZaoneApi.instance.material(materialId),
    );
    return FutureBuilder<MaterialDetail>(
      future: future,
      builder: (context, snap) => AnyImage(
        url: snap.data?.imageUrls.firstOrNull,
        picked: snap.data?.localImages.firstOrNull,
      ),
    );
  }
}

/// 로그인 전 안내
class _NeedLogin extends StatelessWidget {
  const _NeedLogin();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 140),
      child: Column(
        children: [
          Text(
            '로그인하면 저장한 탐색 기록을 볼 수 있어요',
            style: pretendard(20, weight: FontWeight.w700),
          ),
          const SizedBox(height: 24),
          PillButton(
            label: 'Log in',
            onPressed: () => showLoginDialog(context),
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------ D1 · D2 목록

/// Figma v4 `D1 내 탐색기록 빈상태` · `D2 내 탐색기록` · `D2-1 검색 결과`
class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  final _search = TextEditingController();
  Timer? _debounce;
  String _query = '';
  List<MaterialCardInfo>? _items;
  String? _error;

  @override
  void initState() {
    super.initState();
    AuthState.instance.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    AuthState.instance.removeListener(_load);
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (!AuthState.instance.isSignedIn) {
      if (mounted) setState(() => _items = null);
      return;
    }
    setState(() => _error = null);
    final q = _query;
    try {
      final items = await ZaoneApi.instance.myMaterials(query: q);
      if (!mounted || q != _query) return;
      setState(() => _items = items);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    }
  }

  void _onSearch(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      setState(() {
        _query = v.trim();
        _items = null;
      });
      _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final mobile = Responsive.of(context) == ScreenSize.mobile;
    final signedIn = AuthState.instance.isSignedIn;
    final items = _items;
    final sub = _query.isNotEmpty && items != null
        ? '‘$_query’ 검색 결과 ${items.length}건'
        : '저장한 소재와 탐색 결과를 모아 볼 수 있어요';

    final actions = Wrap(
      spacing: 24,
      runSpacing: 12,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SizedBox(
          width: mobile ? double.infinity : 330,
          height: 44,
          child: TextField(
            controller: _search,
            onChanged: _onSearch,
            cursorColor: AppColors.gray900,
            style: pretendard(14, weight: FontWeight.w400),
            decoration: InputDecoration(
              isDense: true,
              hintText: '소재명으로 검색',
              hintStyle: pretendard(
                14,
                weight: FontWeight.w400,
                color: AppColors.gray400,
              ),
              prefixIcon: const Icon(
                Icons.search,
                size: 18,
                color: AppColors.gray500,
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: kFieldBorder),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: AppColors.gray900),
              ),
            ),
          ),
        ),
        PillButton(
          label: '새 소재 등록',
          icon: Icons.add,
          onPressed: () => Navigator.of(context).pushNamed(AppRoutes.register),
        ),
      ],
    );

    Widget body;
    if (!signedIn) {
      body = const _NeedLogin();
    } else if (_error != null) {
      body = LoadState(message: _error, onRetry: _load);
    } else if (items == null) {
      body = const LoadState();
    } else if (items.isEmpty) {
      body = Padding(
        padding: const EdgeInsets.symmetric(vertical: 120),
        child: Column(
          children: [
            Text(
              _query.isNotEmpty
                  ? '‘$_query’에 대한 검색 결과가 없어요'
                  : '아직 저장한 탐색 기록이 없어요',
              style: pretendard(20, weight: FontWeight.w700),
            ),
            if (_query.isEmpty) ...[
              const SizedBox(height: 10),
              Text(
                '결과 화면에서 저장하기를 누르면 이 페이지에서 모아볼 수 있어요',
                style: pretendard(15, color: AppColors.gray500),
              ),
            ],
          ],
        ),
      );
    } else {
      final columns = Responsive.value<int>(
        context,
        desktop: 4,
        tablet: 2,
        mobile: 1,
      );
      body = Padding(
        padding: const EdgeInsets.only(top: 24),
        child: ResponsiveGrid(
          columns: columns,
          gap: 24,
          runGap: 24,
          children: [
            for (final m in items) _MaterialCard(info: m, onReturn: _load),
          ],
        ),
      );
    }

    return PageScaffold(
      bottomGap: 120,
      body: PageBody(
        maxWidth: 1200,
        padding: EdgeInsets.fromLTRB(
          Responsive.pagePadding(context),
          mobile ? 40 : 108,
          Responsive.pagePadding(context),
          0,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Flex(
              direction: mobile ? Axis.vertical : Axis.horizontal,
              crossAxisAlignment: mobile
                  ? CrossAxisAlignment.start
                  : CrossAxisAlignment.end,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '내 탐색 기록',
                      style: pretendard(
                        mobile ? 26 : 34,
                        weight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(sub, style: pretendard(14, color: AppColors.gray600)),
                  ],
                ),
                if (mobile) const SizedBox(height: 20) else const Spacer(),
                if (signedIn) actions,
              ],
            ),
            body,
          ],
        ),
      ),
    );
  }
}

class _MaterialCard extends StatelessWidget {
  const _MaterialCard({required this.info, required this.onReturn});

  final MaterialCardInfo info;
  final VoidCallback onReturn;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () async {
          await Navigator.of(
            context,
          ).pushNamed(AppRoutes.historyPath('${info.id}'));
          onReturn();
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: 240 / 176,
              child: _MaterialPhoto(materialId: info.id),
            ),
            Container(
              color: AppColors.gray50,
              padding: const EdgeInsets.fromLTRB(20, 18, 16, 18),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          info.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: pretendard(18, weight: FontWeight.w700),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '최근 탐색 ${formatDate(info.lastExploredAt)}',
                          style: pretendard(14, color: AppColors.gray600),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: AppColors.gray900),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ------------------------------------------------------------ D3 상세

/// Figma v4 `D3_내 탐색기록` · `D3-2 삭제` · `D3-2 삭제 완료`
class HistoryDetailPage extends StatefulWidget {
  const HistoryDetailPage({super.key, required this.materialId});

  final int materialId;

  @override
  State<HistoryDetailPage> createState() => _HistoryDetailPageState();
}

class _HistoryDetailPageState extends State<HistoryDetailPage> {
  MaterialDetail? _material;
  List<ExplorationItem>? _items;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final api = ZaoneApi.instance;
      final results = await Future.wait([
        api.material(widget.materialId),
        api.materialExplorations(widget.materialId),
      ]);
      if (!mounted) return;
      setState(() {
        _material = results[0] as MaterialDetail;
        _items = results[1] as List<ExplorationItem>;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    }
  }

  Future<void> _reExplore() async {
    final agreed = await showAiConsentDialog(context);
    if (!agreed || !mounted) return;
    Navigator.of(
      context,
    ).pushNamed(AppRoutes.registerWithMaterial(widget.materialId));
  }

  Future<void> _delete(ExplorationItem item) async {
    final name = _material?.form.name ?? '';
    final label = '$name · 탐색 ${item.sequence}';
    final ok = await showDialog<bool>(
      context: context,
      barrierColor: kDim,
      builder: (dialogContext) => PanelDialog(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const PanelTitle(
              '기록을 삭제할까요?',
              subtitle: '이 기록만 삭제돼요. 삭제하면 다시 볼 수 없어요.',
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              color: AppColors.gray100,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '삭제할 탐색 기록',
                    style: pretendard(12, color: AppColors.gray500),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '$label (놀이 장면 3개)',
                    style: pretendard(14, weight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            PanelActions(
              cancelLabel: '닫기',
              confirmLabel: '삭제',
              onConfirm: () => Navigator.of(dialogContext).pop(true),
            ),
          ],
        ),
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await ZaoneApi.instance.deleteExploration(item.id);
      SessionCache.evictExploration(item.id);
      if (!mounted) return;
      setState(() => _items?.remove(item));
      showToast(context, '${josa(label, '을', '를')} 삭제했어요');
      // 남은 기록이 없으면 소재 목록으로 돌아간다 (목록은 돌아가면서 새로 불러온다).
      if (_items?.isEmpty ?? true) {
        SessionCache.evictMaterial(widget.materialId);
        final nav = Navigator.of(context);
        var foundList = false;
        nav.popUntil((route) {
          if (route.settings.name == AppRoutes.history) {
            foundList = true;
            return true;
          }
          return route.isFirst;
        });
        if (!foundList) nav.pushNamed(AppRoutes.history);
      }
    } on ApiException catch (e) {
      if (mounted) showToast(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!AuthState.instance.isSignedIn) {
      return const PageScaffold(body: _NeedLogin());
    }
    final m = _material;
    final items = _items;
    if (m == null || items == null) {
      return PageScaffold(
        body: LoadState(
          message: _error,
          onRetry: _error == null ? null : _load,
        ),
      );
    }
    final mobile = Responsive.of(context) == ScreenSize.mobile;
    final f = m.form;
    Widget fact(String k, String v) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(k, style: pretendard(14, color: AppColors.gray500)),
        const SizedBox(height: 10),
        Text(
          v.isEmpty ? '-' : v,
          style: pretendard(16, weight: FontWeight.w600),
        ),
      ],
    );
    final photo = SizedBox(
      width: mobile ? double.infinity : 280,
      child: AspectRatio(
        aspectRatio: 280 / 226,
        child: _MaterialPhoto(materialId: m.id, detail: m),
      ),
    );
    final info = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          f.name,
          style: pretendard(mobile ? 28 : 40, weight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Text(
          f.resolvedDescription,
          style: pretendard(mobile ? 15 : 20, color: AppColors.gray600),
        ),
        const SizedBox(height: 24),
        Wrap(
          spacing: 40,
          runSpacing: 16,
          children: [
            fact('형태', f.shapes.join(', ')),
            fact('크기', f.sizeThickness),
            fact('등록일', formatDate(m.createdAt)),
            fact('탐색', '${items.length}회'),
          ],
        ),
        const SizedBox(height: 24),
        PillButton(
          label: '이 소재로 다시 탐색',
          icon: Icons.refresh,
          fontSize: 16,
          height: 48,
          onPressed: _reExplore,
        ),
      ],
    );
    final head = mobile
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [photo, const SizedBox(height: 20), info],
          )
        : Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              photo,
              const SizedBox(width: 32),
              Expanded(child: info),
            ],
          );

    return PageScaffold(
      bottomGap: 40,
      body: PageBody(
        maxWidth: 1200,
        padding: EdgeInsets.fromLTRB(
          Responsive.pagePadding(context),
          mobile ? 40 : 105,
          Responsive.pagePadding(context),
          0,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            head,
            const SizedBox(height: 40),
            const Divider(height: 1, color: AppColors.gray500),
            const SizedBox(height: 30),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              runSpacing: 8,
              children: [
                Text(
                  '탐색 기록 ${items.length}건',
                  style: pretendard(18, weight: FontWeight.w700),
                ),
                Text(
                  '각 탐색은 생성 당시의 소재 정보로 보관되며, 소재 정보를 수정해도 이전 결과는 바뀌지 않습니다.',
                  style: pretendard(13, color: AppColors.gray500),
                ),
              ],
            ),
            const SizedBox(height: 20),
            for (final item in items) ...[
              _RunCard(
                item: item,
                purpose: f.intendedActivity,
                onDelete: () => _delete(item),
              ),
              const SizedBox(height: 20),
            ],
          ],
        ),
      ),
    );
  }
}

class _RunCard extends StatelessWidget {
  const _RunCard({
    required this.item,
    required this.purpose,
    required this.onDelete,
  });

  final ExplorationItem item;
  final String purpose;
  final VoidCallback onDelete;

  static const _labelColors = {
    SceneType.explore: Color(0xFF7B4DDB),
    SceneType.transform: Color(0xFFE0451F),
    SceneType.combine: Color(0xFF9A7A00),
  };

  @override
  Widget build(BuildContext context) {
    final mobile = Responsive.of(context) == ScreenSize.mobile;
    final future = SessionCache.explorationFuture(
      item.id,
      () => ZaoneApi.instance.exploration(item.id),
    );
    final prompt = item.additionalPrompt?.trim() ?? '';
    final info = SizedBox(
      width: mobile ? double.infinity : 200,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '탐색 ${item.sequence}',
            style: pretendard(18, weight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          Text(
            formatDateTime(item.createdAt),
            style: pretendard(12, color: AppColors.gray500),
          ),
          const SizedBox(height: 8),
          Text(
            '알아보고 싶은 활용 · ${purpose.isEmpty ? '-' : purpose}',
            style: pretendard(13),
          ),
          const SizedBox(height: 8),
          Text(
            '추가 조건 · ${prompt.isEmpty ? '없음' : prompt}',
            style: pretendard(13, color: AppColors.gray600),
          ),
        ],
      ),
    );
    final thumbs = FutureBuilder<Exploration>(
      future: future,
      builder: (context, snap) => Row(
        children: [
          for (final t in SceneType.values) ...[
            if (t != SceneType.explore) const SizedBox(width: 6),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AspectRatio(
                    aspectRatio: 190 / 110,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: AnyImage(
                        url: snap.data?.scene(t)?.imageUrl,
                        asset: snap.data?.scene(t)?.imageAsset,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    t.label,
                    style: pretendard(
                      11,
                      weight: FontWeight.w700,
                      color: _labelColors[t]!,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
    final buttons = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        BoxButton(
          label: '삭제',
          icon: Icons.delete_outline,
          color: kError,
          onPressed: onDelete,
        ),
        const SizedBox(width: 24),
        BoxButton(
          label: '결과 보기',
          onPressed: () => Navigator.of(
            context,
          ).pushNamed(AppRoutes.resultPath('${item.id}')),
        ),
      ],
    );
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(border: Border.all(color: AppColors.gray500)),
      child: mobile
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                info,
                const SizedBox(height: 16),
                thumbs,
                const SizedBox(height: 16),
                buttons,
              ],
            )
          : Row(
              children: [
                info,
                const SizedBox(width: 24),
                Expanded(child: thumbs),
                const SizedBox(width: 24),
                buttons,
              ],
            ),
    );
  }
}
