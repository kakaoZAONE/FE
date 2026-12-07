import 'package:flutter/material.dart';

import '../../data/models.dart';
import '../../theme/app_colors.dart';
import '../../widgets/responsive.dart';
import '../../widgets/ui_kit.dart';

enum SceneCardState { ready, loading, failed }

/// 놀이 장면 카드 (Figma A3 · B6 · C1)
///
/// 1200 x 524 이미지 + 검정 설명 영역, 모서리 16, 왼쪽 위 방향 라벨.
class PlaySceneCard extends StatelessWidget {
  const PlaySceneCard({
    super.key,
    required this.type,
    this.scene,
    this.state = SceneCardState.ready,
    this.onRegenerate,
    this.regenerating = false,
    this.regenerated = false,
    this.failMessage,
    this.onImageError,
  });

  final SceneType type;
  final PlayScene? scene;
  final SceneCardState state;

  /// '이 장면만 다시 만들기' (C1) · 실패 시 '다시 시도'
  final VoidCallback? onRegenerate;
  final bool regenerating;

  /// 이 장면을 다시 만들었으면 버튼이 '다시 만들었어요'로 바뀐다 (Figma C2_b-2)
  final bool regenerated;
  final String? failMessage;

  /// 장면 이미지를 못 불러왔을 때 (만료된 주소 → 새로 받기)
  final VoidCallback? onImageError;

  @override
  Widget build(BuildContext context) {
    final mobile = Responsive.of(context) == ScreenSize.mobile;
    final loading = state == SceneCardState.loading || regenerating;
    final failed = state == SceneCardState.failed && !regenerating;

    Widget image;
    if (loading || failed) {
      image = ColoredBox(
        color: const Color(0xFFE2E2E2),
        child: failed
            ? Center(
                child: Icon(
                  Icons.image_not_supported_outlined,
                  size: 48,
                  color: AppColors.gray400,
                ),
              )
            : null,
      );
    } else {
      image = AnyImage(
        url: scene?.imageUrl,
        asset: scene?.imageAsset,
        onError: onImageError,
      );
    }

    Widget bottom;
    if (loading) {
      bottom = Container(
        width: double.infinity,
        padding: EdgeInsets.all(mobile ? 20 : 30),
        decoration: BoxDecoration(
          color: AppColors.screen,
          border: Border.all(color: AppColors.gray900),
          borderRadius: BorderRadius.vertical(
            bottom: Radius.circular(mobile ? 16 : 32),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _bar(134, 24),
            const SizedBox(height: 10),
            FractionallySizedBox(widthFactor: 0.7, child: _bar(null, 18)),
          ],
        ),
      );
    } else if (failed) {
      bottom = Container(
        width: double.infinity,
        padding: EdgeInsets.all(mobile ? 20 : 30),
        color: Colors.black,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${type.label} 장면을 만들지 못했어요',
              style: pretendard(
                mobile ? 18 : 22,
                weight: FontWeight.w700,
                color: AppColors.screen,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              failMessage ?? '아래에서 다시 시도해 주세요.',
              style: pretendard(mobile ? 14 : 16, color: AppColors.screen),
            ),
            if (onRegenerate != null) ...[
              SizedBox(height: mobile ? 16 : 20),
              _SmallWhiteButton(label: '다시 시도', onTap: onRegenerate!),
            ],
          ],
        ),
      );
    } else {
      bottom = Container(
        width: double.infinity,
        // Figma A3·C1: 좌우 60 · 상하 30, 제목 32 · 설명 24 (Bold), 간격 10
        padding: mobile
            ? const EdgeInsets.all(20)
            : const EdgeInsets.symmetric(horizontal: 60, vertical: 30),
        color: Colors.black,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              scene?.title ?? '',
              style: pretendard(
                mobile ? 18 : 32,
                weight: FontWeight.w700,
                color: AppColors.screen,
                letterSpacing: mobile ? -0.36 : -0.64,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              scene?.description ?? '',
              style: pretendard(
                mobile ? 14 : 24,
                weight: mobile ? FontWeight.w400 : FontWeight.w700,
                color: AppColors.screen,
                height: mobile ? 1.5 : 1.3,
                letterSpacing: mobile ? 0 : -0.48,
              ),
            ),
            if (onRegenerate != null) ...[
              SizedBox(height: mobile ? 16 : 20),
              _SmallWhiteButton(
                label: regenerated ? '다시 만들었어요' : '이 장면만 다시 만들기',
                onTap: onRegenerate!,
              ),
            ],
          ],
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(mobile ? 16 : 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Stack(
            children: [
              AspectRatio(aspectRatio: 1200 / 524, child: image),
              Positioned(
                left: mobile ? 12 : 40,
                top: mobile ? 12 : 30,
                child: _TypeLabel(type.label, small: mobile),
              ),
            ],
          ),
          bottom,
        ],
      ),
    );
  }

  Widget _bar(double? width, double height) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: const Color(0xFFE2E2E2),
      borderRadius: BorderRadius.circular(100),
    ),
  );
}

class _TypeLabel extends StatelessWidget {
  const _TypeLabel(this.label, {this.small = false});

  final String label;
  final bool small;

  @override
  Widget build(BuildContext context) {
    return Container(
      // Figma: 흰 바탕 · 검정 테두리 · 글자 30 Regular · 안쪽 40×10
      padding: EdgeInsets.symmetric(
        horizontal: small ? 14 : 40,
        vertical: small ? 4 : 10,
      ),
      decoration: BoxDecoration(
        color: AppColors.screen,
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: AppColors.gray900),
      ),
      child: Text(
        label,
        style: pretendard(
          small ? 15 : 30,
          weight: small ? FontWeight.w600 : FontWeight.w400,
          letterSpacing: small ? 0 : -0.6,
        ),
      ),
    );
  }
}

class _SmallWhiteButton extends StatelessWidget {
  const _SmallWhiteButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: AppColors.screen,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.refresh, size: 16, color: AppColors.gray900),
              const SizedBox(width: 6),
              Text(label, style: pretendard(13, weight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }
}

/// 장면 카드 세 장을 세로로 (사이 38, Figma)
class SceneList extends StatelessWidget {
  const SceneList({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1200),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) const SizedBox(height: 38),
              children[i],
            ],
          ],
        ),
      ),
    );
  }
}
