import 'package:flutter/material.dart';

import '../../core/external_links.dart';
import '../../widgets/app_button.dart';
import '../../widgets/login_dialog.dart';
import '../../widgets/notch_banner.dart';
import '../../widgets/responsive.dart';
import '../auth/auth_state.dart';

/// 샘플 화면 아래 배너 두 개 — Login · Contact (Figma A2 · A3)
class SampleBanners extends StatelessWidget {
  const SampleBanners({super.key});

  @override
  Widget build(BuildContext context) {
    final contact = NotchBanner(
      dark: true,
      eyebrow: 'Contact',
      title: '우리 회사 소재, 자원에 제안해 보세요',
      body:
          '실제 소재 제공과 교육 활용은 자원과 따로 협의해요.\n'
          '결과를 PDF로 받아 두면 내부 검토와 문의에 바로 쓸 수 있어요.',
      action: AppButton(
        label: 'ZAONE 바로가기',
        variant: AppButtonVariant.light,
        onPressed: () => ExternalLinks.open(ExternalLinks.zaoneLab),
      ),
    );
    return ListenableBuilder(
      listenable: AuthState.instance,
      builder: (context, _) {
        if (AuthState.instance.isSignedIn) return contact;
        final login = NotchBanner(
          eyebrow: 'Login',
          title: '결과를 보관하고 싶다면',
          body: '로그인하면 마음에 든 결과를 내 탐색 기록에 저장하고\n언제든 다시 볼 수 있어요',
          action: AppButton(
            label: '로그인하러 가기',
            onPressed: () => showLoginDialog(context),
          ),
        );
        if (Responsive.of(context) != ScreenSize.desktop) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [login, const SizedBox(height: 20), contact],
          );
        }
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: login),
              const SizedBox(width: 20),
              Expanded(child: contact),
            ],
          ),
        );
      },
    );
  }
}
