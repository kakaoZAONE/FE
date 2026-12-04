import 'package:flutter/material.dart';

import '../app/app_routes.dart';
import '../features/auth/auth_state.dart';
import 'ui_kit.dart';

/// Figma `D4_로그아웃` — 로그아웃할까요? [닫기] [로그아웃]
Future<void> showLogoutDialog(BuildContext context) async {
  final ok = await showDialog<bool>(
    context: context,
    barrierColor: kDim,
    builder: (context) => PanelDialog(
      width: 420,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const PanelTitle('로그아웃할까요?', center: true),
          const SizedBox(height: 32),
          PanelActions(
            cancelLabel: '닫기',
            confirmLabel: '로그아웃',
            mutedCancel: true,
            onConfirm: () => Navigator.of(context).pop(true),
          ),
        ],
      ),
    ),
  );
  if (ok != true) return;
  final error = await AuthState.instance.signOut();
  if (!context.mounted) return;
  if (error != null) {
    showToast(context, error, error: true);
    return;
  }
  final route = ModalRoute.of(context)?.settings.name ?? '';
  if (route.startsWith(AppRoutes.history) ||
      route == AppRoutes.my ||
      route.startsWith('/result/')) {
    Navigator.of(context).pushNamedAndRemoveUntil(AppRoutes.home, (_) => false);
  }
}
