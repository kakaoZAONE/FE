import 'package:flutter/material.dart';

import '../app/app_routes.dart';
import '../features/auth/auth_state.dart';
import 'form_widgets.dart';
import 'ui_kit.dart';

/// Figma v4 `D1 로그인` 창 (D1-1 입력 · D1-2 오류 · D1-3 입력 완료)
///
/// 회사 이메일 · 비밀번호를 다 입력해야 [로그인]이 켜진다.
/// 로그인에 성공하면 true를 돌려준다.
Future<bool> showLoginDialog(BuildContext context) async {
  final result = await showDialog<bool>(
    context: context,
    barrierColor: kDim,
    builder: (_) => const _LoginDialog(),
  );
  return result ?? false;
}

class _LoginDialog extends StatefulWidget {
  const _LoginDialog();

  @override
  State<_LoginDialog> createState() => _LoginDialogState();
}

class _LoginDialogState extends State<_LoginDialog> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  String? _error;
  bool _busy = false;

  bool get _filled =>
      _email.text.trim().isNotEmpty && _password.text.isNotEmpty;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_filled || _busy) return;
    setState(() => _busy = true);
    final error = await AuthState.instance.signIn(
      email: _email.text,
      password: _password.text,
    );
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _busy = false;
        _error = error;
      });
      return;
    }
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final hasError = _error != null;
    return PanelDialog(
      width: 562,
      padding: const EdgeInsets.fromLTRB(40, 36, 40, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const PanelTitle('로그인', center: true),
          const SizedBox(height: 32),
          LabeledInput(
            label: '회사 이메일',
            hint: 'zaone@company.com',
            controller: _email,
            autofocus: true,
            error: hasError,
            keyboardType: TextInputType.emailAddress,
            onChanged: (_) => setState(() => _error = null),
            onSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: 16),
          LabeledInput(
            label: '비밀번호',
            hint: '8자 이상 숫자 입력',
            controller: _password,
            obscure: true,
            error: hasError,
            onChanged: (_) => setState(() => _error = null),
            onSubmitted: (_) => _submit(),
          ),
          SizedBox(
            height: 56,
            child: hasError
                ? Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(
                      _error!,
                      style: pretendard(13, color: kError),
                    ),
                  )
                : null,
          ),
          PanelActions(
            cancelLabel: '취소',
            confirmLabel: '로그인',
            mutedCancel: true,
            busy: _busy,
            onCancel: () => Navigator.of(context).pop(false),
            onConfirm: _filled && !hasError ? _submit : null,
          ),
          const SizedBox(height: 24),
          Center(
            child: InlineLinkRow(
              text: '처음이신가요?',
              link: '계정 만들기',
              onTap: () {
                final navigator = Navigator.of(context);
                navigator.pop(false);
                navigator.pushNamed(AppRoutes.signup);
              },
            ),
          ),
          const SizedBox(height: 4),
        ],
      ),
    );
  }
}
