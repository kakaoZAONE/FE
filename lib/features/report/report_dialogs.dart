import 'dart:convert';

import 'package:flutter/material.dart';

import '../../core/external_links.dart';
import '../../core/image_pick/picked_image.dart';
import '../../core/open_html.dart';
import '../../data/models.dart';
import '../../theme/app_colors.dart';
import '../../widgets/ui_kit.dart';

/// PDF 리포트에 들어갈 내용 (결과 화면 · 샘플 공통)
class ReportData {
  const ReportData({
    required this.form,
    required this.scenes,
    this.companyName,
    this.createdAt,
    this.coverUrl,
    this.coverAsset,
    this.coverPicked,
  });

  final MaterialForm form;
  final List<PlayScene> scenes;
  final String? companyName;
  final DateTime? createdAt;
  final String? coverUrl;
  final String? coverAsset;
  final PickedImage? coverPicked;

  String get fileName {
    final d = createdAt ?? DateTime.now();
    final name = form.name.trim().isEmpty ? '소재' : form.name.trim();
    return '자원도감_${name.replaceAll(RegExp(r'\s+'), '')}_${formatDate(d, sep: '')}';
  }
}

String _esc(String v) => const HtmlEscape().convert(v);

String? _imageSrc({String? url, String? asset, PickedImage? picked}) {
  if (picked != null) {
    return 'data:${picked.mimeType.isEmpty ? 'image/jpeg' : picked.mimeType};'
        'base64,${base64Encode(picked.bytes)}';
  }
  // 리포트는 blob: 새 창에서 열리므로 상대 주소가 풀리지 않는다 → 전부 절대 주소로.
  // (경로 URL 전략이라 Uri.base가 /samples/1 같은 주소여서 'assets/..'도 틀어졌었다)
  final origin = Uri.base.origin;
  if (url != null && url.isNotEmpty) {
    return Uri.parse('$origin/').resolve(url).toString();
  }
  if (asset != null) return '$origin/assets/$asset';
  return null;
}

/// A4 3쪽 리포트 HTML (Figma C3 미리보기 구성: 표지·소재 정보 / 놀이 장면 / 다음 단계)
String buildReportHtml(ReportData d) {
  final f = d.form;
  final date = formatDate(d.createdAt ?? DateTime.now());
  String row(String k, String v) =>
      '<tr><th>${_esc(k)}</th><td>${_esc(v.isEmpty ? '-' : v)}</td></tr>';
  String join(Iterable<String> v) => v.join(' · ');
  final cover = _imageSrc(
    url: d.coverUrl,
    asset: d.coverAsset,
    picked: d.coverPicked,
  );
  final footer =
      '자원(ZAONE) × Team ZAONE · AI가 생성한 장면은 가상의 예시입니다';

  final scenes = StringBuffer();
  for (var i = 0; i < d.scenes.length; i++) {
    final s = d.scenes[i];
    final img = _imageSrc(url: s.imageUrl, asset: s.imageAsset);
    final usage = (s.usageFrom != null && s.usageTo != null)
        ? '<p class="usage">${_esc(s.usageFrom!)} → ${_esc(s.usageTo!)}</p>'
        : '';
    scenes.write('''
<div class="scene">
  ${img == null ? '<div class="ph"></div>' : '<img src="$img">'}
  <div>
    <p class="tag">0${i + 1} ${_esc(s.type.label)} · ${_esc(_english(s.type))}</p>
    <h3>${_esc(s.title)}</h3>
    $usage
    <p>${_esc(s.description)}</p>
    ${s.appliedFeatures.isEmpty ? '' : '<p class="meta"><b>활용한 특성</b> ${_esc(join(s.appliedFeatures))}</p>'}
    ${s.preUseChecks.isEmpty ? '' : '<p class="meta"><b>활용 전 확인</b> ${_esc(join(s.preUseChecks))}</p>'}
  </div>
</div>''');
  }

  final features = f.features.map(MaterialCategories.featureLabel);
  return '''<!doctype html>
<html lang="ko"><head><meta charset="utf-8">
<title>${_esc(d.fileName)}</title>
<style>
@page { size: A4; margin: 16mm; }
* { box-sizing: border-box; -webkit-print-color-adjust: exact; print-color-adjust: exact; }
body { font-family: Pretendard, "Apple SD Gothic Neo", "Noto Sans KR", sans-serif; color: #1A1E22; margin: 0; }
.page { page-break-after: always; min-height: 262mm; position: relative; padding-bottom: 14mm; }
.page:last-child { page-break-after: auto; }
.brand { font-weight: 800; letter-spacing: 1px; }
.sub { color: #7E8286; font-size: 11px; margin: 4px 0 18px; }
h1 { font-size: 26px; margin: 0 0 14px; }
h2 { font-size: 17px; margin: 0 0 4px; }
h3 { font-size: 15px; margin: 2px 0 6px; }
.facts { display: flex; gap: 28px; font-size: 11px; margin-bottom: 14px; }
.facts span { color: #7E8286; display: block; margin-bottom: 2px; }
.cover { width: 100%; height: 300px; object-fit: cover; border-radius: 4px; background: #E9ECEF; }
table { width: 100%; border-collapse: collapse; font-size: 12px; margin-top: 16px; }
th { width: 120px; text-align: left; color: #65696D; font-weight: 500; padding: 7px 0; border-bottom: 1px solid #E9ECEF; }
td { padding: 7px 0; border-bottom: 1px solid #E9ECEF; }
.scene { display: flex; gap: 14px; margin-bottom: 16px; font-size: 12px; line-height: 1.5; }
.scene img, .scene .ph { width: 230px; height: 150px; object-fit: cover; border-radius: 4px; background: #E9ECEF; flex-shrink: 0; }
.tag { color: #7E8286; font-size: 11px; margin: 0; }
.usage { color: #4C5054; margin: 0 0 4px; }
.meta { margin: 4px 0 0; color: #33373B; }
.meta b { color: #65696D; font-weight: 500; margin-right: 6px; }
.box { background: #F2F4F6; border-radius: 4px; padding: 12px 14px; font-size: 12px; line-height: 1.6; margin-bottom: 14px; }
.check li { list-style: none; margin: 4px 0; }
.check li::before { content: "☐ "; }
.foot { position: absolute; bottom: 0; left: 0; right: 0; display: flex; justify-content: space-between; font-size: 9px; color: #979B9F; }
</style></head><body>
<section class="page">
  <div class="brand">ZAONE</div>
  <p class="sub">소재 놀이 확장 리포트 · Material Play Report</p>
  <h1>${_esc(f.name)}</h1>
  <div class="facts">
    ${d.companyName == null ? '' : '<div><span>기업명</span>${_esc(d.companyName!)}</div>'}
    <div><span>생성일</span>$date</div>
    <div><span>탐색 목적</span>${_esc(f.intendedActivity.isEmpty ? '-' : f.intendedActivity)}</div>
  </div>
  ${cover == null ? '' : '<img class="cover" src="$cover">'}
  <table>
    ${row('기존 쓰임', f.previousUse)}
    ${row('재질', join(f.materialTypes))}
    ${row('형태', join(f.shapes))}
    ${row('크기 및 두께', f.sizeThickness)}
    ${row('색상', f.color)}
    ${row('물성 및 특징', join(features))}
    ${row('알아보고 싶은 활용', f.intendedActivity)}
    ${row('기타 특이사항 및 제약', f.constraints)}
  </table>
  <div class="foot"><span>${_esc(footer)}</span><span>1 / 3</span></div>
</section>
<section class="page">
  <p class="sub">OPEN MANUAL · 열린 설명서</p>
  <h2>놀이 확장 제안 3가지</h2>
  <p class="sub">같은 소재를 탐색·변형·조합 세 방향으로 넓힌 활용 제안입니다.</p>
  $scenes
  <div class="foot"><span>${_esc(footer)}</span><span>2 / 3</span></div>
</section>
<section class="page">
  <h2>다음 단계</h2>
  <p class="sub">Next Steps</p>
  <div class="box">실제 소재 제공과 교육 활용은 자원 공식 문의로 협의합니다.<br>
  자원 홈페이지 www.zaone.org<br>
  문의 시 준비하면 좋은 정보: 소재명과 발생 공정 · 대략적인 수량과 발생 주기 · 보관 상태와 위치 · 담당자 연락처</div>
  <h2>이 문서에 대하여</h2>
  <div class="box">이 문서의 장면 이미지와 활용 제안은 AI가 생성한 가상의 예시입니다. 소재의 안전성·위생·강도를 보증하지 않으며, 실제 사용 적합성은 자원의 검토가 필요합니다.</div>
  <h2>내부 검토 메모</h2>
  <p class="sub">Internal Review</p>
  <ul class="check">
    <li>제공 가능한 수량과 발생 주기 확인</li>
    <li>세척·위생 처리 가능 여부 확인</li>
    <li>담당 부서(ESG·사회공헌) 협의</li>
    <li>자원 공식 문의 진행</li>
  </ul>
  <div class="foot"><span>${_esc(footer)}</span><span>3 / 3</span></div>
</section>
<script>
window.addEventListener('load', function () {
  // 이미지가 모두 받아진 뒤에 인쇄 창을 연다 (늦게 오는 이미지는 최대 8초까지 기다림)
  var imgs = Array.prototype.slice.call(document.images);
  var waits = imgs.map(function (img) {
    if (img.complete) return Promise.resolve();
    return new Promise(function (r) { img.onload = r; img.onerror = r; });
  });
  var timeout = new Promise(function (r) { setTimeout(r, 8000); });
  Promise.race([Promise.all(waits), timeout]).then(function () {
    setTimeout(function () { window.print(); }, 300);
  });
});
</script>
</body></html>''';
}

String _english(SceneType t) => switch (t) {
  SceneType.explore => 'Explore',
  SceneType.transform => 'Transform',
  SceneType.combine => 'Combine',
};

/// Figma `C3 pdf 저장` → 다운로드 (`C3-1` 완료 · 실패)
Future<void> showPdfDialog(BuildContext context, ReportData data) =>
    showDialog<void>(
      context: context,
      barrierColor: kDim,
      builder: (dialogContext) => PanelDialog(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const PanelTitle('PDF로 받기'),
            const SizedBox(height: 16),
            Container(
              height: 260,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.gray50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  for (var i = 0; i < 3; i++) ...[
                    if (i > 0) const SizedBox(width: 10),
                    Expanded(child: _PagePreview(data: data, page: i)),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'PDF에는 ‘AI가 만든 가상 장면’ 안내가 함께 들어가요',
              style: pretendard(13, color: AppColors.gray700),
            ),
            const SizedBox(height: 28),
            PanelActions(
              cancelLabel: '닫기',
              confirmLabel: '다운로드',
              onConfirm: () {
                final ok = openHtmlDocument(buildReportHtml(data));
                Navigator.of(dialogContext).pop();
                showToast(
                  context,
                  ok
                      ? '새 창의 인쇄 화면에서 ‘PDF로 저장’을 선택해 주세요 · ${data.fileName}.pdf'
                      : 'PDF를 만들지 못했어요. 팝업 차단을 해제하고 다시 시도해 주세요.',
                );
              },
            ),
          ],
        ),
      ),
    );

class _PagePreview extends StatelessWidget {
  const _PagePreview({required this.data, required this.page});

  final ReportData data;
  final int page;

  @override
  Widget build(BuildContext context) {
    Widget line(double factor) => FractionallySizedBox(
      widthFactor: factor,
      alignment: Alignment.centerLeft,
      child: Container(
        height: 3,
        margin: const EdgeInsets.only(top: 5),
        color: AppColors.gray100,
      ),
    );
    final List<Widget> body;
    if (page == 0) {
      body = [
        Text(
          data.form.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: pretendard(8, weight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 56,
          width: double.infinity,
          child: AnyImage(
            url: data.coverUrl,
            asset: data.coverAsset,
            picked: data.coverPicked,
          ),
        ),
        for (var i = 0; i < 6; i++) line(i.isEven ? 0.9 : 0.6),
      ];
    } else if (page == 1) {
      body = [
        for (final s in data.scenes.take(3))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                SizedBox(
                  width: 34,
                  height: 26,
                  child: AnyImage(url: s.imageUrl, asset: s.imageAsset),
                ),
                const SizedBox(width: 4),
                Expanded(child: Column(children: [line(0.9), line(0.6)])),
              ],
            ),
          ),
      ];
    } else {
      body = [for (var i = 0; i < 12; i++) line(i % 3 == 0 ? 0.5 : 0.9)];
    }
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: const BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Color(0x14000000), blurRadius: 4)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: body,
      ),
    );
  }
}

/// Figma `C4 자원랩 연결` — 자원에 문의하기
Future<void> showContactDialog(BuildContext context) => showDialog<void>(
  context: context,
  barrierColor: kDim,
  builder: (dialogContext) => PanelDialog(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PanelTitle(
          '자원에 문의하기',
          subtitle: '자원도감은 문의 접수나 계약을 맡지 않아요. 실제 활용 문의는 자원에서 진행해요',
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
          color: const Color(0xFFF0F0F0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '문의할 때 이런 정보가 있으면 좋아요',
                style: pretendard(13, color: AppColors.gray700),
              ),
              for (final t in const [
                '자원도감 결과 PDF',
                '소재명과 발생 공정',
                '대략적인 수량과 발생 주기',
                '보관 상태와 위치',
                '담당자 연락처',
              ])
                Padding(
                  padding: const EdgeInsets.only(left: 16, top: 14),
                  child: Text(
                    '•  $t',
                    style: pretendard(13, color: AppColors.gray700),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        PanelActions(
          cancelLabel: '닫기',
          confirmLabel: '자원 홈페이지로 이동',
          onConfirm: () {
            Navigator.of(dialogContext).pop();
            ExternalLinks.open(ExternalLinks.zaoneContact);
          },
        ),
      ],
    ),
  ),
);
