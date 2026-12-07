import 'package:flutter/material.dart';

import '../../app/app_routes.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/form_widgets.dart';
import '../../widgets/login_dialog.dart';
import '../../widgets/page_scaffold.dart';
import '../../widgets/ui_kit.dart';
import 'auth_state.dart';

/// Figma v4 `D2 회원가입` · `D2-2` 오류 ① ~ ④
///
/// 가운데 카드 562(테두리 gray/100) — 기업명 · 이메일 · 비밀번호 · 비밀번호 확인 · 필수 동의.
/// 가입하면 바로 로그인되고(게스트 결과도 계정으로 옮겨진다) 이전 화면으로 돌아간다.
class SignupPage extends StatefulWidget {
  const SignupPage({super.key});

  @override
  State<SignupPage> createState() => _SignupPageState();
}

class _SignupPageState extends State<SignupPage> {
  final _company = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _agreed = false;
  SignupError? _error;
  bool _busy = false;

  @override
  void dispose() {
    _company.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  bool get _ready =>
      _agreed &&
      _company.text.trim().isNotEmpty &&
      _email.text.trim().isNotEmpty &&
      _password.text.isNotEmpty &&
      _confirm.text.isNotEmpty;

  Future<void> _submit() async {
    if (!_ready || _busy) return;
    setState(() => _busy = true);
    final error = await AuthState.instance.signUp(
      companyName: _company.text,
      email: _email.text,
      password: _password.text,
      passwordConfirm: _confirm.text,
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
    });
    if (error == null) {
      showToast(context, '가입을 완료했어요');
      final navigator = Navigator.of(context);
      if (navigator.canPop()) {
        navigator.pop();
      } else {
        navigator.pushReplacementNamed(AppRoutes.home);
      }
    }
  }

  void _clear() {
    if (_error != null) setState(() => _error = null);
    setState(() {});
  }

  Widget _field(
    String label,
    String hint,
    TextEditingController controller,
    SignupField field, {
    bool obscure = false,
    TextInputType? keyboardType,
  }) {
    final error = _error?.field == field;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LabeledInput(
          label: label,
          hint: hint,
          controller: controller,
          obscure: obscure,
          error: error,
          keyboardType: keyboardType,
          onChanged: (_) => _clear(),
          onSubmitted: (_) => _submit(),
        ),
        if (error) ...[
          const SizedBox(height: 6),
          Text(_error!.message, style: pretendard(13, color: kError)),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return PageScaffold(
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 562),
            child: Container(
              padding: const EdgeInsets.fromLTRB(40, 36, 40, 28),
              decoration: BoxDecoration(
                color: AppColors.screen,
                border: Border.all(color: AppColors.gray100),
                borderRadius: BorderRadius.circular(2),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const PanelTitle('계정 만들기', center: true),
                  const SizedBox(height: 32),
                  _field('기업명', '예) 주식회사 OO섬유', _company, SignupField.company),
                  const SizedBox(height: 16),
                  _field(
                    '회사 이메일',
                    'zaone@company.com',
                    _email,
                    SignupField.email,
                    keyboardType: TextInputType.emailAddress,
                  ),
                  const SizedBox(height: 16),
                  _field(
                    '비밀번호',
                    '영문, 숫자 포함 8자 이상',
                    _password,
                    SignupField.password,
                    obscure: true,
                  ),
                  const SizedBox(height: 16),
                  _field(
                    '비밀번호 확인',
                    '영문, 숫자 포함 8자 이상',
                    _confirm,
                    SignupField.passwordConfirm,
                    obscure: true,
                  ),
                  const SizedBox(height: 28),
                  _AgreeRow(
                    value: _agreed,
                    onChanged: (v) => setState(() => _agreed = v),
                    onDetail: () =>
                        Navigator.of(context).pushNamed(AppRoutes.guideData),
                  ),
                  if (_error?.field == SignupField.general) ...[
                    const SizedBox(height: 16),
                    Text(
                      _error!.message,
                      textAlign: TextAlign.center,
                      style: pretendard(13, color: kError),
                    ),
                  ],
                  const SizedBox(height: 32),
                  PillButton(
                    label: '가입하고 시작하기',
                    expand: true,
                    busy: _busy,
                    onPressed: _ready ? _submit : null,
                  ),
                  const SizedBox(height: 28),
                  Center(
                    child: InlineLinkRow(
                      text: '이미 계정이 있나요?',
                      link: '로그인',
                      onTap: () => showLoginDialog(context),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 체크박스 + '(필수)' 동의 문구 + 서비스안내 링크
class _AgreeRow extends StatelessWidget {
  const _AgreeRow({
    required this.value,
    required this.onChanged,
    required this.onDetail,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final VoidCallback onDetail;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          checked: value,
          label: '서비스 이용 안내와 AI·데이터 처리 안내 동의',
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              onTap: () => onChanged(!value),
              child: Container(
                width: 22,
                height: 22,
                // Figma D2: 체크 전 gray/200 바탕 + 흰 체크, 체크 후 검정 (radius 5)
                decoration: BoxDecoration(
                  color: value ? AppColors.gray900 : AppColors.gray200,
                  border: Border.all(
                    color: value ? AppColors.gray900 : AppColors.gray200,
                  ),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: const Icon(Icons.check, size: 16, color: Colors.white),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GestureDetector(
                onTap: () => onChanged(!value),
                child: Text(
                  '이용 안내와 AI·데이터 처리 방식에 동의합니다 (필수)',
                  style: AppTextStyles.body13.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.gray900,
                    height: 22 / 14,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              MouseRegion(
                cursor: SystemMouseCursors.click,
                child: GestureDetector(
                  onTap: onDetail,
                  child: Text(
                    '자세한 내용은 서비스안내 페이지에서 확인할 수 있습니다. >',
                    style: AppTextStyles.body13.copyWith(
                      fontSize: 10,
                      color: AppColors.gray400,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
