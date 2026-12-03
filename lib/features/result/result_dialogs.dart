import 'package:flutter/material.dart';

import '../../data/models.dart';
import '../../theme/app_colors.dart';
import '../../widgets/ui_kit.dart';

/// Figma `C2 재탐색` · `C2_b-1 특정 장면 재탐색` — 추가 조건(선택)을 받는다.
///
/// 확인하면 입력한 문구(빈 문자열 가능), 닫으면 null.
Future<String?> showPromptDialog(BuildContext context, {SceneType? scene}) =>
    showDialog<String>(
      context: context,
      barrierColor: kDim,
      builder: (_) => _PromptDialog(scene: scene),
    );

class _PromptDialog extends StatefulWidget {
  const _PromptDialog({this.scene});

  final SceneType? scene;

  @override
  State<_PromptDialog> createState() => _PromptDialogState();
}

class _PromptDialogState extends State<_PromptDialog> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final single = widget.scene != null;
    OutlineInputBorder border(Color c) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(4),
      borderSide: BorderSide(color: c),
    );
    return PanelDialog(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PanelTitle(
            single ? '이 장면만 다시 만들기' : '다시 탐색',
            subtitle: single
                ? '원하는 조건을 적으면 ${widget.scene!.label} 장면을 새로 만들어요.'
                : '지금 조건으로 세 장면을 새로 만들어요.\n새 결과는 저장하기를 눌러야 내 탐색 기록에 남아요.',
          ),
          const SizedBox(height: 18),
          Text('추가 조건(선택)', style: pretendard(13, weight: FontWeight.w600)),
          const SizedBox(height: 8),
          TextField(
            controller: _text,
            maxLines: 5,
            maxLength: 100,
            onChanged: (_) => setState(() {}),
            cursorColor: AppColors.gray900,
            style: pretendard(14, weight: FontWeight.w400),
            buildCounter:
                (context, {required currentLength, required isFocused, required maxLength}) =>
                    Text(
                      '$currentLength/${maxLength ?? 100}',
                      style: pretendard(12, color: AppColors.gray400),
                    ),
            decoration: InputDecoration(
              hintText: '예) 20명 이상이 함께하는 활동이면 좋겠어요',
              hintStyle: pretendard(
                14,
                weight: FontWeight.w400,
                color: AppColors.gray400,
              ),
              contentPadding: const EdgeInsets.all(12),
              enabledBorder: border(AppColors.gray100),
              focusedBorder: border(AppColors.gray900),
              border: border(AppColors.gray100),
            ),
          ),
          const SizedBox(height: 8),
          GrayNote(
            single
                ? '이전 탐색 장면은 저장되지 않습니다.'
                : '새 결과는 저장하기를 눌러야 내 탐색 기록에 남아요.',
          ),
          const SizedBox(height: 24),
          PanelActions(
            cancelLabel: '닫기',
            confirmLabel: single ? '다시 시도' : '새로 만들기',
            onConfirm: () => Navigator.of(context).pop(_text.text.trim()),
          ),
        ],
      ),
    );
  }
}
