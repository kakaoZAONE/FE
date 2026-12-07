import 'package:flutter/material.dart';

import '../core/image_pick/picked_image.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'responsive.dart';

/// Figma v4 공통 요소 — 둥근 버튼 · 칩 · 단계 표시 · 하단 바 · 창

const kFieldBorder = Color(0xFFD9DCE1);
const kDim = Color(0x8C0F1115);
const kError = Color(0xFFE00052);

TextStyle pretendard(
  double size, {
  FontWeight weight = FontWeight.w500,
  Color color = AppColors.gray900,
  double? height,
  double letterSpacing = 0,
}) => TextStyle(
  fontFamily: AppFonts.pretendard,
  fontSize: size,
  fontWeight: weight,
  color: color,
  height: height ?? AppTextStyles.pretendardNormal,
  letterSpacing: letterSpacing,
);

enum PillVariant { dark, outline, muted, white }

/// 알약 모양 버튼 (radius 100). [onPressed]가 null이면 비활성(gray/300 배경).
class PillButton extends StatefulWidget {
  const PillButton({
    super.key,
    required this.label,
    this.onPressed,
    this.variant = PillVariant.dark,
    this.height = 50,
    this.fontSize = 18,
    this.minWidth = 0,
    this.icon,
    this.expand = false,
    this.busy = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final PillVariant variant;
  final double height;
  final double fontSize;
  final double minWidth;
  final IconData? icon;
  final bool expand;
  final bool busy;

  @override
  State<PillButton> createState() => _PillButtonState();
}

class _PillButtonState extends State<PillButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null && !widget.busy;
    final (bg, fg, border) = switch (widget.variant) {
      PillVariant.dark => (
        enabled || widget.busy ? AppColors.gray900 : AppColors.gray300,
        AppColors.screen,
        null,
      ),
      PillVariant.outline => (
        AppColors.screen,
        enabled ? AppColors.gray900 : AppColors.gray300,
        enabled ? AppColors.gray900 : AppColors.gray200,
      ),
      PillVariant.muted => (
        AppColors.gray100,
        enabled ? AppColors.gray900 : AppColors.gray400,
        null,
      ),
      PillVariant.white => (
        AppColors.screen,
        enabled ? AppColors.gray600 : AppColors.gray300,
        null,
      ),
    };
    final content = widget.busy
        ? SizedBox(
            width: widget.fontSize,
            height: widget.fontSize,
            child: CircularProgressIndicator(strokeWidth: 2, color: fg),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.icon != null) ...[
                Icon(widget.icon, size: widget.fontSize + 4, color: fg),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Text(
                  widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: pretendard(
                    widget.fontSize,
                    weight: FontWeight.w600,
                    color: fg,
                    letterSpacing: -0.02 * widget.fontSize,
                  ),
                ),
              ),
            ],
          );
    return MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : MouseCursor.defer,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: enabled ? widget.onPressed : null,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 120),
          opacity: enabled && _hover ? 0.85 : 1,
          child: Container(
            height: widget.height,
            constraints: BoxConstraints(minWidth: widget.minWidth),
            padding: EdgeInsets.symmetric(horizontal: widget.height * 0.5),
            alignment: widget.expand ? Alignment.center : null,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(100),
              border: border == null ? null : Border.all(color: border),
            ),
            child: widget.expand
                ? content
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [Flexible(child: content)],
                  ),
          ),
        ),
      ),
    );
  }
}

/// 흰 바탕 · 1px 테두리 작은 버튼 (C1 '다시 탐색' · 'PDF로 받기' · '저장하기')
class BoxButton extends StatelessWidget {
  const BoxButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.dark = false,
    this.expand = false,
    this.height = 40,
    this.color,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool dark;
  final bool expand;
  final double height;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final fg =
        color ??
        (dark
            ? AppColors.screen
            : (enabled ? AppColors.gray900 : AppColors.gray300));
    return MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : MouseCursor.defer,
      child: GestureDetector(
        onTap: onPressed,
        child: Container(
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: expand ? Alignment.center : null,
          decoration: BoxDecoration(
            color: dark ? AppColors.gray900 : AppColors.screen,
            borderRadius: BorderRadius.circular(dark ? 100 : 4),
            border: dark ? null : Border.all(color: color ?? AppColors.gray900),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18, color: fg),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: pretendard(15, weight: FontWeight.w600, color: fg),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 선택 칩 (radius 100, 좌우 20 · 상하 10, 글자 16)
class SelectChip extends StatelessWidget {
  const SelectChip({
    super.key,
    required this.label,
    required this.selected,
    this.onTap,
    this.filledWhenIdle = true,
    this.width,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  /// 선택 안 된 칩에도 회색 바탕을 깐다 (입력 화면). 읽기 전용은 false.
  final bool filledWhenIdle;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final bg = selected
        ? AppColors.gray900
        : (filledWhenIdle ? AppColors.gray100 : Colors.transparent);
    final fg = selected
        ? AppColors.screen
        : AppColors.gray400; // Figma B2 칩 기본 글자 gray/400
    return MouseRegion(
      cursor: onTap != null ? SystemMouseCursors.click : MouseCursor.defer,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: width,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          alignment: width == null ? null : Alignment.center,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(100),
          ),
          child: Text(
            label,
            maxLines: 1,
            softWrap: false,
            style: pretendard(
              16,
              weight: FontWeight.w600,
              color: fg,
              letterSpacing: 0.32,
            ),
          ),
        ),
      ),
    );
  }
}

/// 단계 표시 '1. 사진 등록 · 2. 소재 입력 · 3. 결과 확인'
class StepPills extends StatelessWidget {
  const StepPills({super.key, required this.current});

  /// 0부터
  final int current;

  static const labels = ['1. 사진 등록', '2. 소재 입력', '3. 결과 확인'];

  @override
  Widget build(BuildContext context) {
    final compact = Responsive.of(context) == ScreenSize.mobile;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.gray50,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < labels.length; i++)
            Container(
              width: compact ? 96 : 146,
              height: 42,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: i == current ? AppColors.gray900 : Colors.transparent,
                borderRadius: BorderRadius.circular(100),
              ),
              child: Text(
                labels[i],
                style: pretendard(
                  compact ? 12 : 14,
                  color: i == current ? AppColors.screen : AppColors.gray400,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// 흐름 화면 제목 줄 — 왼쪽 제목 · 설명, 오른쪽 단계 표시
class FlowHeading extends StatelessWidget {
  const FlowHeading({
    super.key,
    required this.title,
    this.subtitle,
    this.subtitleWidget,
    this.step,
  });

  final String title;
  final String? subtitle;
  final Widget? subtitleWidget;
  final int? step;

  @override
  Widget build(BuildContext context) {
    final mobile = Responsive.of(context) == ScreenSize.mobile;
    final texts = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: pretendard(
            mobile ? 26 : 34,
            weight: FontWeight.w700,
            letterSpacing: -0.68,
          ),
        ),
        if (subtitle != null || subtitleWidget != null) ...[
          const SizedBox(height: 16),
          subtitleWidget ??
              Text(subtitle!, style: pretendard(15, color: AppColors.gray800)),
        ],
      ],
    );
    if (step == null) return texts;
    if (Responsive.of(context) != ScreenSize.desktop) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StepPills(current: step!),
          const SizedBox(height: 24),
          texts,
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: texts),
        const SizedBox(width: 24),
        StepPills(current: step!),
      ],
    );
  }
}

/// 화면 아래 고정 바 — [이전] · [다음]
class FlowBottomBar extends StatelessWidget {
  const FlowBottomBar({
    super.key,
    this.onBack,
    this.onNext,
    this.nextLabel = '다음',
    this.showBack = true,
    this.busy = false,
  });

  final VoidCallback? onBack;
  final VoidCallback? onNext;
  final String nextLabel;
  final bool showBack;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final pad = Responsive.value<double>(
      context,
      desktop: 120,
      tablet: 40,
      mobile: 20,
    );
    return Container(
      height: 84,
      decoration: const BoxDecoration(
        color: AppColors.screen,
        border: Border(top: BorderSide(color: AppColors.gray100)),
      ),
      padding: EdgeInsets.symmetric(horizontal: pad),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Row(
            children: [
              if (showBack)
                PillButton(
                  label: '이전',
                  variant: PillVariant.outline,
                  onPressed: onBack,
                ),
              const Spacer(),
              PillButton(label: nextLabel, onPressed: onNext, busy: busy),
            ],
          ),
        ),
      ),
    );
  }
}

/// 가운데 흰 창 (radius 2, 그림자). 너비 기본 520.
class PanelDialog extends StatelessWidget {
  const PanelDialog({
    super.key,
    required this.child,
    this.width = 520,
    this.padding = const EdgeInsets.fromLTRB(32, 32, 32, 28),
  });

  final Widget child;
  final double width;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: width),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: AppColors.screen,
            borderRadius: BorderRadius.circular(2),
            border: Border.all(color: AppColors.gray900),
            boxShadow: const [
              BoxShadow(
                color: Color(0x1742475B),
                offset: Offset(0, 18),
                blurRadius: 22.5,
              ),
            ],
          ),
          child: SingleChildScrollView(child: child),
        ),
      ),
    );
  }
}

/// 창 제목 + 설명
class PanelTitle extends StatelessWidget {
  const PanelTitle(this.title, {super.key, this.subtitle, this.center = false});

  final String title;
  final String? subtitle;
  final bool center;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: center
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        Text(
          title,
          textAlign: center ? TextAlign.center : TextAlign.start,
          style: pretendard(center ? 22 : 18, weight: FontWeight.w700),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 8),
          Text(
            subtitle!,
            textAlign: center ? TextAlign.center : TextAlign.start,
            style: pretendard(13, color: AppColors.gray500, height: 1.5),
          ),
        ],
      ],
    );
  }
}

/// 창 아래 버튼 두 개 — 왼쪽 글자 버튼, 오른쪽 검정 알약
class PanelActions extends StatelessWidget {
  const PanelActions({
    super.key,
    required this.cancelLabel,
    required this.confirmLabel,
    this.onCancel,
    this.onConfirm,
    this.busy = false,
    this.mutedCancel = false,
  });

  final String cancelLabel;
  final String confirmLabel;
  final VoidCallback? onCancel;
  final VoidCallback? onConfirm;
  final bool busy;

  /// 회색 바탕 취소 버튼 (로그인 · 분석 완료 창)
  final bool mutedCancel;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: PillButton(
            label: cancelLabel,
            variant: mutedCancel ? PillVariant.muted : PillVariant.white,
            onPressed: onCancel ?? () => Navigator.of(context).pop(),
            expand: true,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: PillButton(
            label: confirmLabel,
            onPressed: onConfirm,
            busy: busy,
            expand: true,
          ),
        ),
      ],
    );
  }
}

/// 회색 안내 상자
class GrayNote extends StatelessWidget {
  const GrayNote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.gray100,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(text, style: pretendard(13, color: AppColors.gray700)),
    );
  }
}

/// 서버 이미지 · 앱 이미지 · 방금 고른 사진을 같은 방식으로 보여준다.
class AnyImage extends StatelessWidget {
  const AnyImage({
    super.key,
    this.url,
    this.asset,
    this.picked,
    this.fit = BoxFit.cover,
    this.onError,
  });

  final String? url;
  final String? asset;
  final PickedImage? picked;
  final BoxFit fit;

  /// 서버 이미지를 못 불러왔을 때 (주소 유효기간이 지났을 수 있다 → 새 주소 받기)
  final VoidCallback? onError;

  @override
  Widget build(BuildContext context) {
    Widget fallback() => asset != null
        ? Image.asset(asset!, fit: fit)
        : const ColoredBox(color: AppColors.gray100);
    if (picked != null) {
      return Image.memory(picked!.bytes, fit: fit, gaplessPlayback: true);
    }
    if (url != null && url!.isNotEmpty) {
      return Image.network(
        url!,
        fit: fit,
        // S3 등 CORS 설정이 없는 이미지도 <img>로 보여준다.
        webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
        errorBuilder: (_, _, _) {
          if (onError != null) {
            WidgetsBinding.instance.addPostFrameCallback((_) => onError!());
          }
          return fallback();
        },
        loadingBuilder: (context, child, progress) => progress == null
            ? child
            : const ColoredBox(color: AppColors.gray100),
      );
    }
    return fallback();
  }
}

/// 페이지 가운데 정렬 (최대 [maxWidth]) + 좌우 여백
class PageBody extends StatelessWidget {
  const PageBody({
    super.key,
    required this.child,
    this.maxWidth = 1320,
    this.padding,
  });

  final Widget child;
  final double maxWidth;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) {
    final pad = Responsive.pagePadding(context);
    return Padding(
      padding: padding ?? EdgeInsets.symmetric(horizontal: pad),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: SizedBox(width: double.infinity, child: child),
        ),
      ),
    );
  }
}

/// 로딩 · 오류 공통 표시
class LoadState extends StatelessWidget {
  const LoadState({super.key, this.message, this.onRetry});

  final String? message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 160),
      child: Center(
        child: message == null
            ? const CircularProgressIndicator(color: AppColors.gray900)
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    message!,
                    textAlign: TextAlign.center,
                    style: pretendard(16, color: AppColors.gray600),
                  ),
                  if (onRetry != null) ...[
                    const SizedBox(height: 20),
                    PillButton(label: '다시 시도', onPressed: onRetry),
                  ],
                ],
              ),
      ),
    );
  }
}

void showToast(
  BuildContext context,
  String message, {
  String? actionLabel,
  VoidCallback? onAction,
  bool error = false,
}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message, style: pretendard(14, color: AppColors.screen)),
        backgroundColor: error ? kError : AppColors.gray900,
        behavior: SnackBarBehavior.floating,
        width: 560,
        action: actionLabel == null
            ? null
            : SnackBarAction(
                label: actionLabel,
                textColor: AppColors.screen,
                onPressed: onAction ?? () {},
              ),
      ),
    );
}
