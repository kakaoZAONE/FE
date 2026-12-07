import 'package:flutter/material.dart';

import '../../app/app_routes.dart';
import '../../data/local_samples.dart';
import '../../data/models.dart';
import '../../data/zaone_api.dart';
import '../../theme/app_colors.dart';
import '../../widgets/page_scaffold.dart';
import '../../widgets/responsive.dart';
import '../../widgets/ui_kit.dart';
import '../material/material_form_view.dart';
import '../material/play_scene_card.dart';
import '../report/report_dialogs.dart';
import 'sample_banners.dart';

/// Figma v4 `A2 샘플 소재 · 상세` ([showScenes] false) · `A3 샘플 놀이 장면` (true)
class SamplePage extends StatefulWidget {
  const SamplePage({
    super.key,
    required this.sampleId,
    this.showScenes = false,
  });

  final String sampleId;
  final bool showScenes;

  @override
  State<SamplePage> createState() => _SamplePageState();
}

class _SamplePageState extends State<SamplePage> {
  late Future<SampleMaterial> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<SampleMaterial> _load() async {
    try {
      return await ZaoneApi.instance.sample(widget.sampleId);
    } catch (_) {
      // 서버를 못 쓰면 앱에 들어 있는 예시로 보여준다.
      return LocalSamples.byId(widget.sampleId) ?? LocalSamples.all.first;
    }
  }

  void _openSample(String id) {
    if (id == widget.sampleId) return;
    Navigator.of(context).pushReplacementNamed(
      widget.showScenes
          ? AppRoutes.sampleScenesPath(id)
          : AppRoutes.samplePath(id),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PageScaffold(
      body: FutureBuilder<SampleMaterial>(
        future: _future,
        builder: (context, snap) {
          final sample = snap.data;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Head(
                sample: sample,
                sampleId: widget.sampleId,
                showScenes: widget.showScenes,
                onSelect: _openSample,
              ),
              if (sample == null)
                const LoadState()
              else if (widget.showScenes)
                _Scenes(sample: sample)
              else
                _Detail(sample: sample),
              const SizedBox(height: 120),
              const PageBody(child: SampleBanners()),
              const SizedBox(height: 120),
            ],
          );
        },
      ),
    );
  }
}

class _Head extends StatelessWidget {
  const _Head({
    required this.sample,
    required this.sampleId,
    required this.showScenes,
    required this.onSelect,
  });

  final SampleMaterial? sample;
  final String sampleId;
  final bool showScenes;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final mobile = Responsive.of(context) == ScreenSize.mobile;
    final title = showScenes ? (sample?.name ?? '') : '샘플로 체험하기';
    final sub = showScenes
        ? '${josa(sample?.name ?? '', '이', '가')} 탐색·변형·조합 세 가지 놀이로 바뀌는 장면이에요.'
        : '내 소재를 올리기 전에 샘플 소재 4가지로 먼저 체험해 보세요.';
    final texts = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          // Figma A2·A3: 제목 40 Bold · 부제 24 gray/600 · 간격 14
          style: pretendard(
            mobile ? 26 : 40,
            weight: FontWeight.w700,
            letterSpacing: mobile ? -0.52 : -0.8,
          ),
        ),
        const SizedBox(height: 14),
        Text(
          sub,
          style: pretendard(
            mobile ? 15 : 24,
            color: AppColors.gray600,
            letterSpacing: mobile ? 0 : -0.48,
          ),
        ),
        if (showScenes && sample != null) ...[
          const SizedBox(height: 16),
          BoxButton(
            label: 'PDF로 받기',
            height: mobile ? 40 : 50,
            onPressed: () => showPdfDialog(
              context,
              ReportData(
                form: sample!.form,
                scenes: sample!.scenes,
                coverAsset: sample!.coverAsset,
              ),
            ),
          ),
        ],
      ],
    );
    final tabs = SampleTabs(selectedId: sampleId, onSelect: onSelect);
    return PageBody(
      padding: EdgeInsets.fromLTRB(
        Responsive.pagePadding(context),
        mobile ? 32 : 60,
        Responsive.pagePadding(context),
        mobile ? 32 : 50,
      ),
      child: Responsive.of(context) == ScreenSize.desktop
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: texts),
                tabs,
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [texts, const SizedBox(height: 24), tabs],
            ),
    );
  }
}

/// 샘플 4종 동그라미 탭 — 고른 샘플은 테두리 + 아래 꼬리
class SampleTabs extends StatelessWidget {
  const SampleTabs({
    super.key,
    required this.selectedId,
    required this.onSelect,
  });

  final String selectedId;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final size = Responsive.value<double>(
      context,
      desktop: 130,
      tablet: 110,
      mobile: 72,
    );
    return Wrap(
      spacing: Responsive.value<double>(context, desktop: 18, mobile: 8),
      children: [
        for (final s in LocalSamples.all)
          _Tab(
            sample: s,
            size: size,
            selected: s.id == selectedId,
            onTap: () => onSelect(s.id),
          ),
      ],
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({
    required this.sample,
    required this.size,
    required this.selected,
    required this.onTap,
  });

  final SampleMaterial sample;
  final double size;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: sample.name,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: onTap,
          child: Column(
            children: [
              Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected ? AppColors.gray900 : Colors.transparent,
                    width: 2,
                  ),
                ),
                padding: const EdgeInsets.all(2),
                child: ClipOval(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(sample.coverAsset, fit: BoxFit.cover),
                      if (!selected)
                        ColoredBox(color: Colors.black.withValues(alpha: 0.45)),
                      if (!selected)
                        Center(
                          child: Padding(
                            padding: const EdgeInsets.all(6),
                            child: Text(
                              sample.name,
                              textAlign: TextAlign.center,
                              style: pretendard(
                                size < 100 ? 10 : 13,
                                weight: FontWeight.w600,
                                color: AppColors.screen,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              SizedBox(
                height: 12,
                child: selected
                    ? CustomPaint(size: const Size(18, 10), painter: _Tail())
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tail extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(size.width, 0)
      ..close();
    canvas.drawPath(path, Paint()..color = AppColors.gray900);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// A2 — 대표 사진 카드 + '이렇게 등록했어요' 예시 카드
class _Detail extends StatelessWidget {
  const _Detail({required this.sample});

  final SampleMaterial sample;

  @override
  Widget build(BuildContext context) {
    final mobile = Responsive.of(context) == ScreenSize.mobile;
    final pad = mobile ? 20.0 : 30.0;
    Widget blackHead(String title, [String? sub]) => Container(
      width: double.infinity,
      color: Colors.black,
      padding: EdgeInsets.symmetric(horizontal: pad, vertical: 30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: pretendard(
              mobile ? 20 : 24,
              weight: FontWeight.w700,
              color: AppColors.screen,
            ),
          ),
          if (sub != null) ...[
            const SizedBox(height: 8),
            Text(
              sub,
              style: pretendard(mobile ? 14 : 18, color: AppColors.screen),
            ),
          ],
        ],
      ),
    );

    return Container(
      color: AppColors.gray50,
      padding: EdgeInsets.symmetric(vertical: mobile ? 32 : 60),
      child: PageBody(
        maxWidth: 1200,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  blackHead(sample.name),
                  AspectRatio(
                    aspectRatio: 1200 / 524,
                    child: AnyImage(
                      url: sample.coverUrl,
                      asset: sample.coverAsset,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                '예시 이미지이며 소재 등록에 대한 이해를 돕기 위해 AI로 생성되었습니다.',
                style: pretendard(11, color: AppColors.gray400),
              ),
            ),
            const SizedBox(height: 30),
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  blackHead(
                    '${josa(sample.name, '은', '는')} 이렇게 등록했어요',
                    '소재 등록이 막막하다면 아래 작성한 예시를 참고해 보세요!',
                  ),
                  Container(
                    color: AppColors.screen,
                    padding: EdgeInsets.all(mobile ? 20 : 40),
                    child: MaterialFormView(
                      form: sample.form,
                      singleColumn: true,
                      // Figma A2 예시 표에는 '*복수 선택 가능'이 없다
                      showHints: false,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 16,
              runSpacing: 12,
              children: [
                PillButton(
                  label: '내 소재로 탐색하기',
                  variant: PillVariant.outline,
                  height: mobile ? 54 : 96,
                  fontSize: mobile ? 18 : 30,
                  onPressed: () =>
                      Navigator.of(context).pushNamed(AppRoutes.register),
                ),
                PillButton(
                  label: '놀이 장면 보기',
                  height: mobile ? 54 : 96,
                  fontSize: mobile ? 18 : 30,
                  onPressed: () => Navigator.of(
                    context,
                  ).pushNamed(AppRoutes.sampleScenesPath(sample.id)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// A3 — 장면 카드 세 장 + [이전] [내 소재 등록하기]
class _Scenes extends StatelessWidget {
  const _Scenes({required this.sample});

  final SampleMaterial sample;

  @override
  Widget build(BuildContext context) {
    final mobile = Responsive.of(context) == ScreenSize.mobile;
    return PageBody(
      maxWidth: 1200,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: mobile ? 8 : 40),
          SceneList(
            children: [
              for (final type in SceneType.values)
                PlaySceneCard(
                  type: type,
                  scene: sample.scenes.where((s) => s.type == type).firstOrNull,
                ),
            ],
          ),
          const SizedBox(height: 30),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 16,
            runSpacing: 12,
            children: [
              PillButton(
                label: '이전',
                variant: PillVariant.outline,
                height: mobile ? 54 : 96,
                fontSize: mobile ? 18 : 30,
                minWidth: mobile ? 0 : 170,
                onPressed: () {
                  final nav = Navigator.of(context);
                  if (nav.canPop()) {
                    nav.pop();
                  } else {
                    nav.pushReplacementNamed(AppRoutes.samplePath(sample.id));
                  }
                },
              ),
              PillButton(
                label: '내 소재로 탐색하기',
                height: mobile ? 54 : 96,
                fontSize: mobile ? 18 : 30,
                onPressed: () =>
                    Navigator.of(context).pushNamed(AppRoutes.register),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
