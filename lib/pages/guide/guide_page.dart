import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/app_button.dart';
import '../../widgets/design_width.dart';
import '../../widgets/login_dialog.dart';
import '../../widgets/notch_banner.dart';
import '../../widgets/number_tag.dart';
import '../../widgets/page_scaffold.dart';
import '../../widgets/responsive.dart';
import '../home/sections/section_heading.dart';

/// Figma v4 `A4 이용안내` (1368:4439)
///
/// 이용 단계 5개 → AI 안내 → 이용 및 AI·데이터 처리 안내 → 자주 묻는 질문 → 로그인 배너
///
/// Figma 메모: 이용 안내 성격 페이지(A4·A5·D2-1)는 이 페이지 하나로 합친다.
/// 회원가입·B3 동의의 '자세한 내용' 링크는 [focusData]로 데이터 안내 섹션에 바로 내려온다.
class GuidePage extends StatefulWidget {
  const GuidePage({super.key, this.focusData = false});

  /// 들어오자마자 '이용 및 AI·데이터 처리 안내' 섹션으로 스크롤
  final bool focusData;

  static const _steps = [
    (
      '01',
      '샘플로 자원도감 이해하기',
      '기업 소재를 가정해 미리 만든 샘플 4종으로\n자원도감이 어떤 결과를 보여주는지 먼저 확인해 보세요.',
    ),
    ('02', '내 소재 사진 올리기', '소재 전체와 표면이 잘 보이는 사진을 올려 주세요.\n최대 5장까지 올릴 수 있어요.'),
    ('03', '설명은 짧게, 나머지는 아는 만큼만', '소재 이름과 쓰임만 꼭 적고,\n재질·형태·크기는 아는 만큼만 골라 주세요.'),
    ('04', '놀이 장면 3가지 보기', '내 소재로 만든 탐색·변형·조합 장면을 확인해 보세요.'),
    ('05', '저장하고 PDF로 받기', '마음에 든 결과는 저장하거나 PDF로 받아 자원에 문의해 보세요.'),
  ];

  /// 이용 및 AI·데이터 처리 안내 (Figma 1452:7878, 기존 D2-1 서비스 안내)
  static const _dataItems = [
    (
      '서비스가 하는 일',
      '기업이 보유한 소재의 사진과 정보를 바탕으로 놀이 가능성을 가상 장면으로 보여주는 탐색 도구예요. 안전성이나 실제 사용 가능 여부를 판정하지 않아요.',
    ),
    (
      '외부 AI 처리와 사진 전송',
      '분석과 장면 생성을 위해 사진과 입력 정보를 외부 AI 서비스로 보내요. 보내기 전에 꼭 동의를 받아요.',
    ),
    (
      '보관 기간',
      '저장하지 않은 결과는 화면을 벗어나면 다시 볼 수 없어요.\n사진과 결과는 서비스 개선을 위해 생성일로부터 90일간 서버에 보관되고, 저장한 결과는 내 탐색 기록에서 언제든 지울 수 있어요.',
    ),
    ('올리면 안 되는 정보', '얼굴·연락처 같은 개인정보, 회사 로고·내부 문서처럼 민감한 정보가 담긴 사진은 올리지 말아 주세요'),
    ('실제 소재 제공', '자원의 공식 문의와 검토를 거쳐요'),
  ];

  static const _faqs = [
    (
      'Q. 로그인은 언제 필요한가요?',
      'A. 샘플 체험, 결과 보기, PDF 받기는 로그인 없이 할 수 있어요.\n결과를 저장할 때만 로그인하면 돼요.',
    ),
    (
      'Q. 소재 정보를 모두 알아야 하나요?',
      'A. 아니요. 사진과 소재 이름, 기존 쓰임만 있으면 돼요.\n나머지는 아는 것만 골라 주세요.',
    ),
    (
      'Q. AI 놀이 장면은 실제 사용법인가요?',
      'A. 아니요. AI가 제안한 가상의 놀이 예시예요.\n안전성·위생·교육 적합성을 검증한 결과는 아니에요.',
    ),
    (
      'Q. 실제 소재 제공은 어떻게 하나요?',
      'A. 결과를 PDF로 받아 자원에 문의해 주세요.\n실제 제공과 활용은 자원과 협의해서 정해요.',
    ),
  ];

  @override
  State<GuidePage> createState() => _GuidePageState();
}

class _GuidePageState extends State<GuidePage> {
  final _dataKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    if (widget.focusData) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final ctx = _dataKey.currentContext;
        if (ctx != null) Scrollable.ensureVisible(ctx);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final pad = Responsive.pagePadding(context);
    final sectionPad = Responsive.value<double>(
      context,
      desktop: 60,
      tablet: 40,
      mobile: 20,
    );
    final columns = Responsive.value<int>(
      context,
      desktop: 3,
      tablet: 2,
      mobile: 1,
    );

    return PageScaffold(
      // 로그인 배너 아래 ~ 푸터: 2725 - 2448 = 277
      bottomGap: Responsive.value<double>(
        context,
        desktop: 277,
        tablet: 160,
        mobile: 80,
      ),
      body: DesignWidth(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1) 이용 단계
            Padding(
              padding: EdgeInsets.all(sectionPad),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SectionHeading(
                    eyebrow: '자원도감은 어떻게 이용하나요?',
                    title: '부담없이 시작해 보세요!',
                  ),
                  const SizedBox(height: 40),
                  _StepGrid(columns: columns, steps: GuidePage._steps),
                ],
              ),
            ),
            const SizedBox(height: 40),
            // 2) AI 장면 안내
            Padding(
              padding: EdgeInsets.all(sectionPad),
              child: const _AiNotice(),
            ),
            const SizedBox(height: 40),
            // 3) 이용 및 AI·데이터 처리 안내
            Padding(
              key: _dataKey,
              padding: EdgeInsets.all(sectionPad),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SectionHeading(
                    title: '이용 및 AI·데이터 처리 안내',
                    sub: '자원도감이 사진과 정보를 어떻게 쓰는지 알기 쉽게 정리했어요.',
                  ),
                  for (var i = 0; i < GuidePage._dataItems.length; i++) ...[
                    const SizedBox(height: 40),
                    _DataItem(
                      number: '0${i + 1}',
                      title: GuidePage._dataItems[i].$1,
                      body: GuidePage._dataItems[i].$2,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 40),
            // 4) 자주 묻는 질문
            Padding(
              padding: EdgeInsets.all(sectionPad),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SectionHeading(eyebrow: 'Q&A', title: '자주 묻는 질문'),
                  for (final faq in GuidePage._faqs) ...[
                    const SizedBox(height: 40),
                    _FaqRow(question: faq.$1, answer: faq.$2),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 40),
            // 5) 로그인 배너 (1320)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: pad),
              child: NotchBanner(
                eyebrow: 'Login',
                title: '결과는 저장할 때만 로그인하면 돼요',
                body:
                    '샘플 탐색, 소재 등록, AI 분석과 결과 열람은 로그인 없이 할 수 있습니다.\n'
                    '보관하고 싶은 결과가 생기면 로그인한 뒤 내 탐색 기록에 저장해 주세요.',
                action: AppButton(
                  label: '로그인 하러가기',
                  onPressed: () => showLoginDialog(context),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 3개씩 한 줄, 줄마다 아래 보더 gray/500, 카드 사이 20
class _StepGrid extends StatelessWidget {
  const _StepGrid({required this.columns, required this.steps});

  final int columns;
  final List<(String, String, String)> steps;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var start = 0; start < steps.length; start += columns) {
      // 마지막 줄이 덜 찼으면 그 칸들만큼만 그린다 (Figma: 둘째 줄 보더가 카드 2개 폭까지)
      final count = (steps.length - start).clamp(0, columns);
      final cells = <Widget>[];
      for (var i = 0; i < count; i++) {
        if (i > 0) cells.add(const SizedBox(width: 20));
        cells.add(Expanded(child: _StepCard(step: steps[start + i])));
      }
      Widget row = DecoratedBox(
        // 카드 배경 위에 그려야 줄 전체에 보인다
        position: DecorationPosition.foreground,
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.gray500)),
        ),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: cells,
          ),
        ),
      );
      if (count < columns) {
        row = Row(
          children: [
            Expanded(flex: count, child: row),
            Spacer(flex: columns - count),
          ],
        );
      }
      rows.add(row);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: rows,
    );
  }
}

class _StepCard extends StatelessWidget {
  const _StepCard({required this.step});

  final (String, String, String) step;

  @override
  Widget build(BuildContext context) {
    return LeftRuleCard(
      children: [
        NumberTag(step.$1),
        Text(step.$2, style: CardText.title24),
        Text(step.$3, style: CardText.body15),
      ],
    );
  }
}

/// 검정 안내 상자 — 좌우 30, 상하 60, radius 2, 간격 10
class _AiNotice extends StatelessWidget {
  const _AiNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 60),
      decoration: BoxDecoration(
        color: AppColors.gray900,
        borderRadius: BorderRadius.circular(2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'AI가 만든 장면은 새로운 가능성을 보여주는 예시예요.',
            style: AppTextStyles.title24.copyWith(color: AppColors.screen),
          ),
          const SizedBox(height: 10),
          Text(
            '만들어진 이미지로는 소재의 강도·위생·안전성이나 교육 현장에 맞는지 판단할 수 없어요. '
            '실제 제공과 활용은 자원과 따로 협의해요.',
            style: AppTextStyles.body15.copyWith(color: AppColors.screen),
          ),
        ],
      ),
    );
  }
}

/// 질문(흰 칸) + 답(검정 칸 639.5). 좁은 화면에서는 위아래로 쌓는다.
class _FaqRow extends StatelessWidget {
  const _FaqRow({required this.question, required this.answer});

  final String question;
  final String answer;

  @override
  Widget build(BuildContext context) {
    final stacked = Responsive.of(context) != ScreenSize.desktop;
    const border = BorderSide(color: AppColors.gray300);
    final q = Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
      alignment: Alignment.centerLeft,
      decoration: const BoxDecoration(
        color: AppColors.screen,
        border: Border(top: border, left: border, bottom: border),
      ),
      child: Text(question, style: AppTextStyles.title24),
    );
    final a = Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
      alignment: Alignment.centerLeft,
      decoration: const BoxDecoration(
        color: AppColors.gray900,
        border: Border(top: border, left: border),
      ),
      child: Text(
        answer,
        style: AppTextStyles.title24.copyWith(color: AppColors.screen),
      ),
    );
    if (stacked) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [q, a],
      );
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(flex: 6805, child: q),
          // 피그마 1320 중 639.5 — 비율로 유지
          Expanded(flex: 6395, child: a),
        ],
      ),
    );
  }
}

/// 데이터 안내 항목 — 회색 상자(radius 16, 안쪽 32), 초록 번호 · 제목 24 · 본문 18 (Figma 1452:7921)
class _DataItem extends StatelessWidget {
  const _DataItem({
    required this.number,
    required this.title,
    required this.body,
  });

  final String number;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final mobile = Responsive.of(context) == ScreenSize.mobile;
    return Container(
      padding: EdgeInsets.all(mobile ? 20 : 32),
      decoration: BoxDecoration(
        color: AppColors.gray50,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 32,
            child: Text(
              number,
              style: AppTextStyles.title24.copyWith(
                color: const Color(0xFF2E7D4F),
                height: 1.35,
              ),
            ),
          ),
          SizedBox(width: mobile ? 16 : 32),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTextStyles.title24.copyWith(height: 1.35),
                ),
                const SizedBox(height: 8),
                Text(
                  body,
                  style: AppTextStyles.body15.copyWith(
                    fontSize: mobile ? 15 : 18,
                    height: 1.6,
                    letterSpacing: -0.18,
                    color: AppColors.gray600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
