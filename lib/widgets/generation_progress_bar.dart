import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'ui_kit.dart';

/// Indeterminate progress for AI generation; no percentage is shown because
/// the API does not expose token or image-generation progress.
class GenerationProgressBar extends StatelessWidget {
  const GenerationProgressBar({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.gray50,
        border: Border.all(color: AppColors.gray100),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.gray900,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: pretendard(14, color: AppColors.gray700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const LinearProgressIndicator(
            minHeight: 4,
            color: AppColors.gray900,
            backgroundColor: AppColors.gray100,
          ),
        ],
      ),
    );
  }
}
