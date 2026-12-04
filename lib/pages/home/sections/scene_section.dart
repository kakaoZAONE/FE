import 'package:flutter/material.dart';

import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../../widgets/responsive.dart';
import '../../../widgets/sized_asset_image.dart';
import '../home_assets.dart';
import 'section_heading.dart';

/// "원래 쓰임에서는 떠올리기 어려운 활용을 제안합니다" — 탐색/변형/조합 카드
/// 데스크톱 3열 / 태블릿 2열 / 모바일 1열
class SceneSection extends StatelessWidget {
  const SceneSection({super.key});

  static const _scenes = [
    (
      HomeAssets.sceneExplore,
      '탐색',
      '원단을 감던 심을 이어 소리를 전하는 통로로 세워요.\n양 끝에서 말하고 들어 봐요.',
    ),
    (
      HomeAssets.sceneTransform,
      '변형',
      '심을 짧게 잘라 빛 테이블 위에 늘어놓아요.\n겹치는 원과 그림자를 관찰해요.',
    ),
    (HomeAssets.sceneCombine, '조합', '반으로 자른 심을 벽에 이어 붙여\n구슬이 굴러가는 길을 만들어요.'),
  ];

  @override
  Widget build(BuildContext context) {
    final columns = Responsive.value(context, desktop: 3, tablet: 2, mobile: 1);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeading(
          title: '원래 쓰임에서는 떠올리기 어려운 활용을 제안합니다',
          sub: '결과는 탐색·변형·조합 세 방향으로 나뉘며 장면마다 소재가 어떤 새로운 쓰임으로 바뀌는지 함께 보여줍니다.',
        ),
        SizedBox(
          height: Responsive.value<double>(context, desktop: 40, mobile: 24),
        ),
        ResponsiveGrid(
          columns: columns,
          gap: 30,
          runGap: 24,
          children: [
            for (final s in _scenes)
              _SceneCard(image: s.$1, title: s.$2, body: s.$3),
          ],
        ),
      ],
    );
  }
}

class _SceneCard extends StatelessWidget {
  const _SceneCard({
    required this.image,
    required this.title,
    required this.body,
  });

  final String image;
  final String title;
  final String body;

  static const _radius = Radius.circular(16);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: const BorderRadius.vertical(top: _radius),
          // 피그마 420 x 362
          child: AspectRatio(
            aspectRatio: 420 / 362,
            child: SizedAssetImage(image),
          ),
        ),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.gray50,
            border: Border.all(color: const Color(0xC2FFFFFF)),
            borderRadius: const BorderRadius.vertical(bottom: _radius),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppTextStyles.title24),
              const SizedBox(height: 8),
              Text(
                body,
                style: AppTextStyles.title18.copyWith(color: AppColors.gray600),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
