import 'package:flutter/material.dart';

import '../../data/models.dart';
import '../../theme/app_colors.dart';
import '../../widgets/responsive.dart';
import '../../widgets/ui_kit.dart';

/// 소재 정보 표 (Figma B2 입력 · C1 '소재 정보' · A2 샘플 예시)
///
/// 데스크톱은 두 줄(각 625, 사이 71), 좁은 화면은 한 줄로 쌓는다.
/// [editable]이 false면 값만 보여준다.
class MaterialFormView extends StatefulWidget {
  const MaterialFormView({
    super.key,
    required this.form,
    this.categories = MaterialCategories.fallback,
    this.editable = false,
    this.singleColumn = false,
    this.onChanged,
  });

  final MaterialForm form;
  final MaterialCategories categories;
  final bool editable;

  /// 한 줄로 쌓기 (샘플 예시 카드)
  final bool singleColumn;
  final VoidCallback? onChanged;

  @override
  State<MaterialFormView> createState() => _MaterialFormViewState();
}

class _MaterialFormViewState extends State<MaterialFormView> {
  late final Map<String, TextEditingController> _c;

  MaterialForm get f => widget.form;

  @override
  void initState() {
    super.initState();
    _c = {
      'name': TextEditingController(text: f.name),
      'previousUse': TextEditingController(text: f.previousUse),
      'sizeThickness': TextEditingController(text: f.sizeThickness),
      'color': TextEditingController(text: f.color),
      'intendedActivity': TextEditingController(text: f.intendedActivity),
      'constraints': TextEditingController(text: f.constraints),
      'materialTypeOther': TextEditingController(text: f.materialTypeOther),
      'shapeOther': TextEditingController(text: f.shapeOther),
      'featureOther': TextEditingController(text: f.featureOther),
    };
  }

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _changed() {
    setState(() {});
    widget.onChanged?.call();
  }

  void _set(String key, String value) {
    switch (key) {
      case 'name':
        f.name = value;
      case 'previousUse':
        f.previousUse = value;
      case 'sizeThickness':
        f.sizeThickness = value;
      case 'color':
        f.color = value;
      case 'intendedActivity':
        f.intendedActivity = value;
      case 'constraints':
        f.constraints = value;
      case 'materialTypeOther':
        f.materialTypeOther = value;
      case 'shapeOther':
        f.shapeOther = value;
      case 'featureOther':
        f.featureOther = value;
    }
    widget.onChanged?.call();
  }

  void _toggle(Set<String> set, String value) {
    // '모름'은 다른 선택지와 함께 고를 수 없다.
    if (set.contains(value)) {
      set.remove(value);
    } else if (value == '모름') {
      set
        ..clear()
        ..add(value);
    } else {
      set
        ..remove('모름')
        ..add(value);
    }
    _changed();
  }

  Widget _text(String key, String hint) {
    final value = _c[key]!.text;
    if (!widget.editable) {
      return _Box(
        child: Text(
          value.isEmpty ? '-' : value,
          style: pretendard(
            18,
            weight: FontWeight.w400,
            height: 25 / 18,
            letterSpacing: -0.72,
            color: value.isEmpty ? AppColors.gray400 : AppColors.gray900,
          ),
        ),
      );
    }
    return SizedBox(
      height: 45,
      child: TextField(
        controller: _c[key],
        onChanged: (v) => _set(key, v),
        cursorColor: AppColors.gray900,
        cursorWidth: 1,
        style: pretendard(
          18,
          weight: FontWeight.w400,
          height: 25 / 18,
          letterSpacing: -0.72,
        ),
        decoration: InputDecoration(
          isDense: true,
          hintText: hint,
          hintStyle: pretendard(
            15,
            weight: FontWeight.w400,
            color: AppColors.gray400,
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 10,
          ),
          enabledBorder: _border(kFieldBorder),
          focusedBorder: _border(AppColors.gray900),
          border: _border(kFieldBorder),
        ),
      ),
    );
  }

  OutlineInputBorder _border(Color c) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(4),
    borderSide: BorderSide(color: c),
  );

  Widget _chips(
    Set<String> selected,
    List<String> options, {
    String Function(String)? label,
    int columns = 4,
    String? otherKey,
  }) {
    // 읽기 전용도 전체 선택지를 보여주고 고른 것만 진하게 (Figma C1)
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final o in options)
              SelectChip(
                label: label?.call(o) ?? o,
                selected: selected.contains(o),
                filledWhenIdle: widget.editable,
                onTap: widget.editable ? () => _toggle(selected, o) : null,
              ),
          ],
        ),
        if (otherKey != null && selected.contains(MaterialForm.other)) ...[
          const SizedBox(height: 10),
          _text(otherKey, '기타'),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.categories;
    final left = [
      _Row(label: '소재 이름', child: _text('name', '예) 종이관')),
      _Row(
        label: '기존 쓰임',
        child: _text('previousUse', '예) 원단을 감는 데 사용했어요'),
      ),
      _Row(
        label: '재질',
        multi: true,
        child: _chips(
          f.materialTypes,
          c.materialTypes,
          otherKey: 'materialTypeOther',
        ),
      ),
      _Row(
        label: '형태',
        multi: true,
        child: _chips(f.shapes, c.shapes, otherKey: 'shapeOther'),
      ),
    ];
    final right = [
      _Row(
        label: '크기 및 두께',
        child: _text('sizeThickness', '예) 지름 약 8cm, 길이 30~60cm, 두께 약 3mm'),
      ),
      _Row(label: '색상', child: _text('color', '예) 갈색')),
      _Row(
        label: '물성 및 특징',
        multi: true,
        child: _chips(
          f.features,
          c.features,
          label: MaterialCategories.featureLabel,
          otherKey: 'featureOther',
        ),
      ),
      _Row(
        label: '알아보고 싶은 활용',
        child: _text('intendedActivity', '예) 유아 놀이 프로그램'),
      ),
      _Row(
        label: '기타 특이사항 및 제약',
        child: _text('constraints', '소재를 사용할 때 주의할 점이 있나요?'),
      ),
    ];

    Widget column(List<Widget> rows) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < rows.length; i++) ...[
          if (i > 0) const SizedBox(height: 20),
          rows[i],
        ],
      ],
    );

    if (widget.singleColumn || MediaQuery.sizeOf(context).width < 1200) {
      return column([...left, ...right]);
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: column(left)),
        const SizedBox(width: 71),
        Expanded(child: column(right)),
      ],
    );
  }
}

/// 라벨(폭 167) · 간격 20 · 입력
class _Row extends StatelessWidget {
  const _Row({required this.label, required this.child, this.multi = false});

  final String label;
  final Widget child;
  final bool multi;

  @override
  Widget build(BuildContext context) {
    final labelWidget = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: pretendard(
            18,
            weight: FontWeight.w700,
            height: 25 / 18,
            letterSpacing: -0.72,
          ),
        ),
        if (multi) ...[
          const SizedBox(height: 10),
          Text(
            '*복수 선택 가능',
            style: pretendard(12, weight: FontWeight.w400, color: AppColors.gray500),
          ),
        ],
      ],
    );
    final mobile = Responsive.of(context) == ScreenSize.mobile;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: mobile
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [labelWidget, const SizedBox(height: 10), child],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: 167, child: labelWidget),
                const SizedBox(width: 20),
                Expanded(child: child),
              ],
            ),
    );
  }
}

class _Box extends StatelessWidget {
  const _Box({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 45),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        color: const Color(0x7AFFFFFF),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: kFieldBorder),
      ),
      child: child,
    );
  }
}
