import 'package:flutter/material.dart';

import '../../app/app_routes.dart';
import '../../core/api/api_client.dart';
import '../../core/image_pick/picked_image.dart';
import '../../data/local_samples.dart';
import '../../pages/home/home_assets.dart';
import '../../theme/app_colors.dart';
import '../../widgets/ui_kit.dart';
import '../material/material_form_view.dart';

// ------------------------------------------------------------ B3 외부 AI 동의

/// Figma `B3-0` · `B3 외부 AI 동의` — 동의하면 true
Future<bool> showAiConsentDialog(BuildContext context) async =>
    await showDialog<bool>(
      context: context,
      barrierColor: kDim,
      builder: (_) => const _ConsentDialog(),
    ) ??
    false;

class _ConsentDialog extends StatefulWidget {
  const _ConsentDialog();

  @override
  State<_ConsentDialog> createState() => _ConsentDialogState();
}

class _ConsentDialogState extends State<_ConsentDialog> {
  bool _agreed = false;

  @override
  Widget build(BuildContext context) {
    Widget row(String k, String v) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 88,
            child: Text(k, style: pretendard(14, color: AppColors.gray500)),
          ),
          Expanded(child: Text(v, style: pretendard(14, height: 1.5))),
        ],
      ),
    );
    return PanelDialog(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const PanelTitle(
            '외부 AI 처리 안내',
            subtitle: '분석을 위해 등록하신 사진과 입력 정보가 외부 AI 서비스로 전송됩니다.',
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            color: AppColors.gray100,
            child: Column(
              children: [
                row('전송 항목', '소재 사진, 입력한 소재 정보'),
                row('보관 기간', '서비스 개선을 위해 90일간 서버에 보관돼요'),
                row(
                  '주의',
                  '얼굴·연락처 같은 개인정보, 회사 로고·내부 문서처럼\n민감한 정보가 담긴 사진은 올리지 말아 주세요',
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              onTap: () => setState(() => _agreed = !_agreed),
              child: Row(
                children: [
                  Container(
                    width: 20,
                    height: 20,
                    // Figma B3: 체크 전 gray/200 바탕 + 흰 체크, 체크 후 검정
                    decoration: BoxDecoration(
                      color: _agreed ? AppColors.gray900 : AppColors.gray200,
                      border: Border.all(
                        color: _agreed ? AppColors.gray900 : AppColors.gray200,
                      ),
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: const Icon(
                      Icons.check,
                      size: 14,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '위 내용을 확인했으며, 외부 AI 처리에 동의합니다. (필수)',
                      style: pretendard(13, weight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 28, top: 4),
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                // Figma v4 메모: '자세한 내용'은 이용 안내의 데이터 처리 안내 섹션으로
                onTap: () =>
                    Navigator.of(context).pushNamed(AppRoutes.guideData),
                child: Text(
                  '자세한 내용은 개인정보처리방침에서 확인할 수 있습니다.',
                  style: pretendard(
                    11,
                    color: AppColors.gray400,
                  ).copyWith(decoration: TextDecoration.underline),
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          PanelActions(
            cancelLabel: '이전',
            confirmLabel: '동의하고 장면 만들기',
            onCancel: () => Navigator.of(context).pop(false),
            onConfirm: _agreed ? () => Navigator.of(context).pop(true) : null,
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------ B4 분석

/// 분석 창 결과
enum AnalysisOutcome { done, changePhoto, stopped }

/// Figma `B4 소재 분석 중` → `B4-2 완료` / `B4-error 실패`
///
/// [steps] 세 단계(사진 확인 · 형태·질감 분석 · 분석 결과 정리)를 차례로 실행한다.
/// 실제로는 사진 업로드 → 소재 등록 → 정리 순서다.
Future<AnalysisOutcome> showAnalysisDialog(
  BuildContext context, {
  required PickedImage? cover,
  required List<Future<void> Function()> steps,
}) async =>
    await showDialog<AnalysisOutcome>(
      context: context,
      barrierColor: kDim,
      barrierDismissible: false,
      builder: (_) => _AnalysisDialog(cover: cover, steps: steps),
    ) ??
    AnalysisOutcome.stopped;

class _AnalysisDialog extends StatefulWidget {
  const _AnalysisDialog({required this.cover, required this.steps});

  final PickedImage? cover;
  final List<Future<void> Function()> steps;

  @override
  State<_AnalysisDialog> createState() => _AnalysisDialogState();
}

class _AnalysisDialogState extends State<_AnalysisDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _scan = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..repeat(reverse: true);

  int _done = 0;
  String? _error;
  bool _cancelled = false;

  static const _labels = ['사진 확인', '형태·질감 분석', '분석 결과 정리'];

  @override
  void initState() {
    super.initState();
    _run();
  }

  @override
  void dispose() {
    _cancelled = true;
    _scan.dispose();
    super.dispose();
  }

  Future<void> _run() async {
    setState(() => _error = null);
    try {
      for (var i = _done; i < widget.steps.length; i++) {
        await widget.steps[i]();
        if (_cancelled || !mounted) return;
        setState(() => _done = i + 1);
      }
      _scan.stop();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = '잠시 후 다시 시도해 주세요.');
    }
  }

  bool get _finished => _done >= widget.steps.length;

  @override
  Widget build(BuildContext context) {
    final failed = _error != null;
    final title = failed
        ? '분석을 마치지 못했어요'
        : (_finished ? '분석 완료!' : '소재를 분석하고 있어요');
    final sub = failed
        ? '입력한 정보는 그대로 남아 있어요. 다시 시도하거나 사진을 바꿔 보세요.'
        : (_finished ? null : '사진과 입력하신 정보를 함께 살펴보고 있어요!');

    return PanelDialog(
      padding: const EdgeInsets.fromLTRB(32, 32, 32, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 456 / 300,
            child: Stack(
              fit: StackFit.expand,
              children: [
                AnyImage(
                  picked: widget.cover,
                  asset: widget.cover == null
                      ? LocalSamples.all.first.coverAsset
                      : null,
                ),
                if (!_finished && !failed)
                  AnimatedBuilder(
                    animation: _scan,
                    builder: (context, _) => Align(
                      alignment: Alignment(0, -1 + _scan.value * 2),
                      child: Container(
                        height: 48,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              const Color(0x009B6BFF),
                              const Color(0x669B6BFF),
                              const Color(0xFF8B5CF6).withValues(alpha: 0.9),
                            ],
                            stops: const [0, 0.9, 1],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          PanelTitle(title, subtitle: sub, center: true),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
            decoration: BoxDecoration(
              border: Border.all(
                color: _finished ? Colors.transparent : AppColors.gray500,
              ),
            ),
            child: Column(
              children: [
                for (var i = 0; i < _labels.length; i++)
                  _StageRow(
                    label: _labels[i],
                    state: i < _done
                        ? _Stage.done
                        : (i == _done && !failed ? _Stage.active : _Stage.idle),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          if (failed)
            PanelActions(
              cancelLabel: '사진 바꾸기',
              confirmLabel: '다시 시도',
              mutedCancel: true,
              onCancel: () =>
                  Navigator.of(context).pop(AnalysisOutcome.changePhoto),
              onConfirm: _run,
            )
          else if (_finished)
            PanelActions(
              cancelLabel: '이전',
              confirmLabel: '완료',
              mutedCancel: true,
              onCancel: () =>
                  Navigator.of(context).pop(AnalysisOutcome.stopped),
              onConfirm: () => Navigator.of(context).pop(AnalysisOutcome.done),
            )
          else
            PillButton(
              label: '중단하기',
              variant: PillVariant.muted,
              expand: true,
              onPressed: () =>
                  Navigator.of(context).pop(AnalysisOutcome.stopped),
            ),
        ],
      ),
    );
  }
}

enum _Stage { done, active, idle }

class _StageRow extends StatelessWidget {
  const _StageRow({required this.label, required this.state});

  final String label;
  final _Stage state;

  @override
  Widget build(BuildContext context) {
    final icon = switch (state) {
      _Stage.done => const Icon(
        Icons.check_circle,
        size: 18,
        color: AppColors.gray900,
      ),
      _Stage.active => Container(
        width: 16,
        height: 16,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.gray900, width: 2.5),
        ),
      ),
      _Stage.idle => Container(
        width: 16,
        height: 16,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.gray100,
        ),
      ),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          SizedBox(width: 20, child: Center(child: icon)),
          const SizedBox(width: 10),
          Text(
            state == _Stage.active ? '$label · 진행 중' : label,
            style: pretendard(
              14,
              color: state == _Stage.idle
                  ? AppColors.gray500
                  : AppColors.gray900,
            ),
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------ B0

/// Figma `B0 AI 이용 불가 안내`
Future<void> showAiUnavailableDialog(BuildContext context) => showDialog<void>(
  context: context,
  barrierColor: kDim,
  builder: (dialogContext) => PanelDialog(
    width: 460,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PanelTitle(
          '내 소재 탐색은 잠시 이용할 수 없어요',
          subtitle: '현재 [내 소재 탐색하기] 운영이 잠시 중단되어\n지금은 샘플 결과만 볼 수 있어요',
          center: true,
        ),
        const SizedBox(height: 28),
        PanelActions(
          cancelLabel: '확인',
          confirmLabel: '샘플로 탐색하기',
          mutedCancel: true,
          onConfirm: () {
            Navigator.of(dialogContext).pop();
            Navigator.of(context).pushNamed(AppRoutes.samples);
          },
        ),
      ],
    ),
  ),
);

// ------------------------------------------------------------ 예시보기

/// 사진 등록 · 소재 입력의 '예시보기'
///
/// 사진: Figma v4 `B1 예시보기` — '소재 예시 이미지' · 정사각형 사진 · [확인했어요.]
/// 소재 입력: 샘플 종이관 입력 예시
Future<void> showExampleDialog(BuildContext context, {required bool photo}) {
  final sample = LocalSamples.all.first;
  return showDialog<void>(
    context: context,
    barrierColor: kDim,
    builder: (dialogContext) => PanelDialog(
      width: photo ? 520 : 900,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (photo) ...[
            const PanelTitle('소재 예시 이미지'),
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFFF7F8FA),
                border: Border.all(color: AppColors.gray200),
                borderRadius: BorderRadius.circular(2),
              ),
              clipBehavior: Clip.antiAlias,
              child: AspectRatio(
                aspectRatio: 1,
                child: Image.asset(HomeAssets.photoExample, fit: BoxFit.cover),
              ),
            ),
            const SizedBox(height: 24),
            PillButton(
              label: '확인했어요.',
              expand: true,
              onPressed: () => Navigator.of(dialogContext).pop(),
            ),
          ] else ...[
            PanelTitle(
              '${sample.name} 입력 예시',
              subtitle: '소재 등록이 막막하다면 아래 작성한 예시를 참고해 보세요!',
            ),
            const SizedBox(height: 16),
            MaterialFormView(form: sample.form, singleColumn: true),
            const SizedBox(height: 24),
            Align(
              alignment: Alignment.centerRight,
              child: PillButton(
                label: '닫기',
                onPressed: () => Navigator.of(dialogContext).pop(),
              ),
            ),
          ],
        ],
      ),
    ),
  );
}

/// 짧은 대기 (분석 결과 정리 단계)
Future<void> pause([int ms = 600]) =>
    Future<void>.delayed(Duration(milliseconds: ms));
