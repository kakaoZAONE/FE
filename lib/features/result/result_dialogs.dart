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
    return PanelDialog(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PanelTitle(
            single ? '이 장면만 다시 만들기' : '다시 탐색',
            subtitle: single
                ? '원하는 조건을 적으면 [${widget.scene!.label}] 장면을 새로 만들어요.'
                : '지금 조건으로 세 장면을 새로 만들어요.\n새 결과는 저장하기를 눌러야 내 탐색 기록에 남아요.',
          ),
          const SizedBox(height: 15),
          Text('추가 조건(선택)', style: pretendard(13, weight: FontWeight.w400)),
          const SizedBox(height: 10),
          // Figma: 높이 218 상자 안 오른쪽 아래에 글자 수(0/100)
          Container(
            height: 218,
            padding: const EdgeInsets.fromLTRB(10, 15, 10, 15),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: kFieldBorder),
            ),
            child: Column(
              children: [
                Expanded(
                  child: TextField(
                    controller: _text,
                    maxLines: null,
                    expands: true,
                    maxLength: 100,
                    onChanged: (_) => setState(() {}),
                    cursorColor: AppColors.gray900,
                    style: pretendard(15, weight: FontWeight.w400),
                    buildCounter:
                        (
                          context, {
                          required currentLength,
                          required isFocused,
                          required maxLength,
                        }) => null,
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: '예) 20명 이상이 함께하는 활동이면 좋겠어요',
                      hintStyle: pretendard(
                        15,
                        weight: FontWeight.w400,
                        color: AppColors.gray400,
                      ),
                      contentPadding: EdgeInsets.zero,
                      border: InputBorder.none,
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    '${_text.text.characters.length}/100',
                    style: pretendard(15, color: AppColors.gray400),
                  ),
                ),
              ],
            ),
          ),
          // 장면 하나만 다시 만들 때만 안내 (Figma C2_b-1). 전체 다시 탐색은 부제에 같은 안내가 있다.
          if (single) ...[
            const SizedBox(height: 15),
            const GrayNote('이전 탐색 장면은 저장되지 않습니다.'),
          ],
          const SizedBox(height: 24),
          PanelActions(
            cancelLabel: '닫기',
            confirmLabel: single ? '다시 만들기' : '새로 만들기',
            onConfirm: () => Navigator.of(context).pop(_text.text.trim()),
          ),
        ],
      ),
    );
  }
}

/// Figma `C2_b error 특정 장면 재탐색 실패` — 다시 시도하면 true
Future<bool> showRegenerateFailedDialog(BuildContext context) async =>
    await showDialog<bool>(
      context: context,
      barrierColor: kDim,
      builder: (dialogContext) => PanelDialog(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const PanelTitle('이 장면만 다시 만들지 못했어요', subtitle: '잠시 후 다시 시도해 주세요'),
            const SizedBox(height: 24),
            PanelActions(
              cancelLabel: '닫기',
              confirmLabel: '다시 시도',
              onConfirm: () => Navigator.of(dialogContext).pop(true),
            ),
          ],
        ),
      ),
    ) ??
    false;
