import 'dart:convert';

import 'package:flutter/material.dart';

import '../../core/external_links.dart';
import '../../core/image_pick/picked_image.dart';
import '../../core/open_html.dart';
import '../../data/models.dart';
import '../../pages/home/home_assets.dart';
import '../../theme/app_colors.dart';
import '../../widgets/ui_kit.dart';
import '../material/material_form_view.dart';
import '../material/play_scene_card.dart';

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
    this.explorationId,
  });

  final MaterialForm form;
  final List<PlayScene> scenes;
  final String? companyName;
  final DateTime? createdAt;
  final String? coverUrl;
  final String? coverAsset;
  final PickedImage? coverPicked;

  /// 문서 번호용 (샘플은 없음)
  final int? explorationId;

  /// Figma C3: 문서 번호 'OM-20261117-0012' (생성일 + 탐색 번호)
  String? get documentNumber {
    final id = explorationId;
    if (id == null) return null;
    final d = createdAt ?? DateTime.now();
    return 'OM-${formatDate(d, sep: '')}-${id.toString().padLeft(4, '0')}';
  }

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

/// A4 3쪽 리포트 HTML — Figma v4 `C3 pdf 저장` 미리보기 구성
///
/// 모든 쪽: 위 왼쪽 자원도감 로고 · 오른쪽 기업명, 아래 협력 기관 문구
/// 1쪽 소재명 · 정보 4칸 · 대표 사진 · 회색 '소재 정보' 2단 표(칩 포함)
/// 2쪽 놀이 장면 카드 3개 / 3쪽 다음 단계 · 이 문서에 대하여 · 내부 검토 메모
String buildReportHtml(ReportData d) {
  final f = d.form;
  final date = formatDate(d.createdAt ?? DateTime.now());
  final cover = _imageSrc(
    url: d.coverUrl,
    asset: d.coverAsset,
    picked: d.coverPicked,
  );
  final logo = _imageSrc(asset: HomeAssets.logo);
  const org = '자원(ZAONE) × 서울여자대학교 RE:PLAY · 카카오임팩트 Tech for Impact';
  const aiNote = 'AI가 생성한 장면은 가상의 예시입니다';
  final company = d.companyName == null ? '' : _esc(d.companyName!);

  String top() =>
      '<div class="top">${logo == null ? '<b>자원도감</b>' : '<img class="logo" src="$logo">'}'
      '<span>$company</span></div>';
  String foot(bool withAi) =>
      '<div class="foot">${_esc(org)}${withAi ? ' ${_esc(aiNote)}' : ''}</div>';

  String fact(String k, String v) =>
      '<div><span>${_esc(k)}</span><b>${_esc(v.isEmpty ? '-' : v)}</b></div>';
  String input(String k, String v, {bool short = false}) =>
      '<div class="row"><div class="k">${_esc(k)}</div>'
      '<div class="in${short ? ' short' : ''}">${_esc(v.isEmpty ? '-' : v)}</div></div>';
  String chips(
    String k,
    List<String> options,
    Set<String> selected, {
    String Function(String)? label,
    bool grid = true,
  }) {
    final all = [
      ...options,
      for (final s in selected)
        if (!options.contains(s)) s,
    ];
    final items = all
        .map(
          (o) =>
              '<i class="${selected.contains(o) ? 'on' : ''}">${_esc(label?.call(o) ?? o)}</i>',
        )
        .join();
    return '<div class="row"><div class="k">${_esc(k)}<small>*복수 선택 가능</small></div>'
        '<div class="chips${grid ? ' grid' : ''}">$items</div></div>';
  }

  const c = MaterialCategories.fallback;
  final scenes = StringBuffer();
  for (final s in d.scenes) {
    final img = _imageSrc(url: s.imageUrl, asset: s.imageAsset);
    scenes.write('''
<div class="scene">
  <div class="pic">${img == null ? '' : '<img src="$img">'}<em>${_esc(s.type.label)}</em></div>
  <div class="cap"><h3>${_esc(s.title)}</h3><p>${_esc(s.description)}</p></div>
</div>''');
  }

  return '''<!doctype html>
<html lang="ko"><head><meta charset="utf-8">
<title>${_esc(d.fileName)}</title>
<style>
@page { size: A4; margin: 0; }
/* Figma C3 미리보기(폭 140.7) × 5.64 = A4 794px 기준 */
* { box-sizing: border-box; -webkit-print-color-adjust: exact; print-color-adjust: exact; }
body { font-family: Pretendard, "Apple SD Gothic Neo", "Noto Sans KR", sans-serif; color: #1A1E22; margin: 0; }
.page { width: 794px; height: 1123px; position: relative; padding: 57px 66px 60px; page-break-after: always; overflow: hidden; }
.page:last-child { page-break-after: auto; }
.top { position: absolute; top: 15px; left: 66px; right: 66px; display: flex; justify-content: space-between; align-items: center; font-size: 20px; }
.top .logo { height: 16px; }
.foot { position: absolute; bottom: 20px; left: 49px; right: 49px; font-size: 13px; color: #979B9F; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
h1 { font-size: 29px; margin: 0 0 5px; letter-spacing: -0.9px; line-height: 1.25; }
.desc { font-size: 16px; color: #65696D; margin: 0 0 21px; }
.facts { display: grid; grid-template-columns: repeat(4, 1fr); font-size: 13px; margin-bottom: 21px; }
.facts span { display: block; color: #979B9F; margin-bottom: 7px; }
.facts b { display: block; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; padding-right: 6px; }
.cover { width: 100%; height: 437px; object-fit: cover; border: 1px solid #1A1E22; display: block; }
.info { position: absolute; left: 20px; right: 20px; top: 701px; height: 376px; background: #F2F4F6; padding: 7px 33px; overflow: hidden; }
.info h2 { font-size: 18px; margin: 0 0 16px; }
.cols { display: grid; grid-template-columns: 1fr 1fr; gap: 39px; }
.row { display: flex; gap: 11px; padding: 5px 0; font-size: 10px; }
.k { width: 92px; flex-shrink: 0; font-weight: 700; line-height: 1.4; }
.k small { display: block; font-weight: 400; color: #7E8286; font-size: 7px; margin-top: 5px; }
.in { flex: 1; border: 0.5px solid #D9DCE1; border-radius: 2px; padding: 5px 6px; background: rgba(255,255,255,0.48); line-height: 1.4; }
.in.short { flex: 0 0 72%; }
.chips { display: flex; flex-wrap: wrap; gap: 6px; flex: 1; }
.chips.grid i { width: 55px; text-align: center; }
.chips i { font-style: normal; font-weight: 700; font-size: 8.8px; color: #979B9F; padding: 6px 11px; border-radius: 55px; white-space: nowrap; }
.chips i.on { background: #1A1E22; color: #FDFEFF; }
.scenes { display: flex; flex-direction: column; gap: 15px; width: 519px; margin-left: 29px; }
.scene { border-radius: 14px; overflow: hidden; }
.pic { position: relative; height: 226px; background: #E9ECEF; }
.pic img { width: 100%; height: 100%; object-fit: cover; display: block; }
.pic em { position: absolute; left: 17px; top: 13px; background: #fff; border: 0.5px solid #000; border-radius: 43px; padding: 4px 17px; font-style: normal; font-size: 13px; }
.cap { background: #000; color: #fff; padding: 13px 26px; }
.cap h3 { font-size: 14px; margin: 0 0 9px; }
.cap p { font-size: 10.4px; margin: 0; font-weight: 700; line-height: 1.4; }
.box { border: 1px solid #D5D8DC; border-radius: 8px; padding: 18px 20px; margin-bottom: 16px; font-size: 11px; color: #4C5054; line-height: 1.6; }
.box b { display: block; color: #1A1E22; font-size: 12px; margin-bottom: 10px; }
.gray { background: #F7F8FA; border-radius: 8px; padding: 16px 20px; margin-bottom: 20px; font-size: 9.2px; color: #65696D; line-height: 1.7; }
.gray b { display: block; color: #1A1E22; font-size: 10px; margin-bottom: 6px; }
h4 { font-size: 15px; margin: 0 0 15px; }
.check { list-style: none; padding: 0; margin: 0 0 10px; font-size: 10px; color: #33373B; }
.check li { margin: 0 0 8px; display: flex; align-items: center; gap: 8px; }
.check li::before { content: ""; width: 11px; height: 11px; border: 1px solid #979B9F; border-radius: 2px; }
.memo { border-bottom: 1px solid #D5D8DC; height: 35px; }
</style></head><body>
<section class="page">
  ${top()}
  <h1>${_esc(f.name)}</h1>
  <p class="desc">${_esc(f.resolvedDescription)}</p>
  <div class="facts">
    ${fact('기업명', d.companyName ?? '')}
    ${fact('생성일', date)}
    ${fact('문서 번호', d.documentNumber ?? '')}
    ${fact('탐색 목적', f.intendedActivity)}
  </div>
  ${cover == null ? '' : '<img class="cover" src="$cover">'}
  <div class="info">
    <h2>소재 정보</h2>
    <div class="cols">
      <div>
        ${input('소재 이름', f.name, short: true)}
        ${input('기존 쓰임', f.previousUse)}
        ${chips('재질', c.materialTypes, f.materialTypes)}
        ${chips('형태', c.shapes, f.shapes)}
      </div>
      <div>
        ${input('크기 및 두께', f.sizeThickness)}
        ${input('색상', f.color)}
        ${chips('물성 및 특징', c.features, f.features, label: MaterialCategories.featureLabel, grid: false)}
        ${input('알아보고 싶은 활용', f.intendedActivity)}
        ${input('기타 특이사항 및 제약', f.constraints)}
      </div>
    </div>
  </div>
  ${foot(true)}
</section>
<section class="page">
  ${top()}
  <div class="scenes">$scenes</div>
  ${foot(true)}
</section>
<section class="page">
  ${top()}
  <h1 style="margin:25px 0 50px">다음 단계</h1>
  <div class="box"><b>실제 소재 제공과 교육 활용은 자원 공식 문의로 협의합니다</b>
  자원 홈페이지 www.zaone.org<br>
  문의 시 준비하면 좋은 정보: 소재명과 발생 공정 · 대략적인 수량과 발생 주기 · 보관 상태와 위치 · 담당자 연락처</div>
  <div class="gray"><b>이 문서에 대하여</b>이 문서의 장면 이미지와 활용 제안은 AI가 생성한 가상의 예시입니다. 소재의 안전성·위생·강도를 보증하지 않으며, 실제 사용 적합성은 자원의 검토가 필요합니다.</div>
  <h4>내부 검토 메모</h4>
  <ul class="check">
    <li>제공 가능한 수량과 발생 주기 확인</li>
    <li>세척·위생 처리 가능 여부 확인</li>
    <li>담당 부서(ESG·사회공헌) 협의</li>
    <li>자원 공식 문의 진행</li>
  </ul>
  <div class="memo"></div><div class="memo"></div><div class="memo"></div><div class="memo"></div>
  ${foot(false)}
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
            const SizedBox(height: 15),
            // Figma C3: 회색(gray/50) 상자 · 안쪽 20 · radius 12 · 쪽 사이 12
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.gray50,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < 3; i++) ...[
                    if (i > 0) const SizedBox(width: 12),
                    Expanded(
                      child: AspectRatio(
                        aspectRatio: _PagePreview._w / _PagePreview._h,
                        child: _PagePreview(data: data, page: i),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 15),
            Text(
              'PDF에는 ‘AI가 만든 가상 장면’ 안내가 함께 들어가요',
              style: pretendard(13, color: AppColors.gray800),
            ),
            const SizedBox(height: 28),
            PanelActions(
              cancelLabel: '닫기',
              confirmLabel: '다운로드',
              onConfirm: () async {
                final ok = openHtmlDocument(buildReportHtml(data));
                Navigator.of(dialogContext).pop();
                if (ok) {
                  showToast(
                    context,
                    '새 창의 인쇄 화면에서 ‘PDF로 저장’을 선택해 주세요 · ${data.fileName}.pdf',
                  );
                  return;
                }
                // Figma `C3-1 pdf 저장 실패` — [닫기] [다시 시도]
                final retry = await _showPdfFailedDialog(context);
                if (retry && context.mounted) showPdfDialog(context, data);
              },
            ),
          ],
        ),
      ),
    );

Future<bool> _showPdfFailedDialog(BuildContext context) async =>
    await showDialog<bool>(
      context: context,
      barrierColor: kDim,
      builder: (dialogContext) => PanelDialog(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const PanelTitle('PDF를 만들지 못했어요'),
            Text(
              '잠시 후 다시 시도해 주세요.',
              style: pretendard(13, color: AppColors.gray800),
            ),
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

/// PDF 미리보기 한 쪽 — Figma C3 `Pdf 1/3 ~ 3/3`
///
/// 1440 × 2037(A4 비율) 크기로 실제 화면 위젯(소재 정보 표 · 장면 카드)을 그린 뒤
/// 미리보기 칸 크기로 줄인다. 데스크톱 배치가 나오도록 화면 폭을 1440으로 둔다.
class _PagePreview extends StatelessWidget {
  const _PagePreview({required this.data, required this.page});

  final ReportData data;
  final int page;

  static const _w = 1440.0;
  static const _h = 2037.0;
  static const _org = '자원(ZAONE) × 서울여자대학교 RE:PLAY · 카카오임팩트 Tech for Impact';

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    return ColoredBox(
      color: Colors.white,
      child: FittedBox(
        fit: BoxFit.contain,
        alignment: Alignment.topCenter,
        child: MediaQuery(
          data: mq.copyWith(size: const Size(_w, _h)),
          child: SizedBox(
            width: _w,
            height: _h,
            child: Stack(
              children: [
                // 위: 로고 · 기업명
                Positioned(
                  left: 120,
                  right: 120,
                  top: 26,
                  child: Row(
                    children: [
                      Image.asset(HomeAssets.logo, height: 30),
                      const Spacer(),
                      Text(data.companyName ?? '', style: pretendard(36)),
                    ],
                  ),
                ),
                Positioned(
                  left: 36,
                  right: 36,
                  top: 100,
                  bottom: 90,
                  child: switch (page) {
                    0 => _cover(),
                    1 => _scenes(),
                    _ => _next(),
                  },
                ),
                // 아래: 협력 기관 (1·2쪽은 AI 안내까지)
                Positioned(
                  left: 88,
                  right: 88,
                  bottom: 30,
                  child: Text(
                    page < 2 ? '$_org AI가 생성한 장면은 가상의 예시입니다' : _org,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: pretendard(24, color: AppColors.gray400),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _cover() {
    final f = data.form;
    Widget fact(String k, String v) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(k, style: pretendard(24, color: AppColors.gray400)),
          const SizedBox(height: 12),
          Text(
            v.isEmpty ? '-' : v,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: pretendard(24, weight: FontWeight.w700),
          ),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 84),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(f.name, style: pretendard(53, weight: FontWeight.w700)),
              const SizedBox(height: 10),
              Text(
                f.resolvedDescription,
                style: pretendard(29, color: AppColors.gray600),
              ),
              const SizedBox(height: 38),
              Row(
                children: [
                  fact('기업명', data.companyName ?? ''),
                  fact('생성일', formatDate(data.createdAt ?? DateTime.now())),
                  fact('문서 번호', data.documentNumber ?? ''),
                  fact('탐색 목적', f.intendedActivity),
                ],
              ),
              const SizedBox(height: 38),
              Container(
                height: 794,
                decoration: BoxDecoration(
                  border: Border.all(color: AppColors.gray900),
                ),
                child: AnyImage(
                  url: data.coverUrl,
                  asset: data.coverAsset,
                  picked: data.coverPicked,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 40),
        Expanded(
          child: Container(
            color: AppColors.gray50,
            padding: const EdgeInsets.fromLTRB(60, 12, 60, 0),
            child: ClipRect(
              child: OverflowBox(
                alignment: Alignment.topLeft,
                maxHeight: double.infinity,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('소재 정보', style: pretendard(32, weight: FontWeight.w700)),
                    const SizedBox(height: 20),
                    MaterialFormView(form: f),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _scenes() {
    return Align(
      alignment: Alignment.topLeft,
      child: Padding(
        padding: const EdgeInsets.only(left: 87),
        child: SizedBox(
          width: 941,
          child: Column(
            children: [
              for (final t in SceneType.values) ...[
                PlaySceneCard(
                  type: t,
                  scene: data.scenes.where((s) => s.type == t).firstOrNull,
                ),
                const SizedBox(height: 27),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _next() {
    final body = pretendard(19, color: AppColors.gray700, height: 1.6);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 52),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 50),
          Text('다음 단계', style: pretendard(53, weight: FontWeight.w700)),
          const SizedBox(height: 90),
          Container(
            padding: const EdgeInsets.all(36),
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xFFD5D8DC), width: 2),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '실제 소재 제공과 교육 활용은 자원 공식 문의로 협의합니다',
                  style: pretendard(22, weight: FontWeight.w700),
                ),
                const SizedBox(height: 18),
                Text('자원 홈페이지  www.zaone.org', style: body),
                const SizedBox(height: 18),
                Text(
                  '문의 시 준비하면 좋은 정보:  소재명과 발생 공정 · 대략적인 수량과 발생 주기 · 보관 상태와 위치 · 담당자 연락처',
                  style: body,
                ),
              ],
            ),
          ),
          const SizedBox(height: 40),
          Container(
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: const Color(0xFFF7F8FA),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('이 문서에 대하여', style: pretendard(19, weight: FontWeight.w700)),
                const SizedBox(height: 10),
                Text(
                  '이 문서의 장면 이미지와 활용 제안은 AI가 생성한 가상의 예시입니다. 소재의 안전성·위생·강도를 보증하지 않으며, 실제 사용 적합성은 자원의 검토가 필요합니다.',
                  style: pretendard(17, color: AppColors.gray600, height: 1.7),
                ),
              ],
            ),
          ),
          const SizedBox(height: 50),
          Text('내부 검토 메모', style: pretendard(28, weight: FontWeight.w700)),
          const SizedBox(height: 30),
          for (final t in const [
            '제공 가능한 수량과 발생 주기 확인',
            '세척·위생 처리 가능 여부 확인',
            '담당 부서(ESG·사회공헌) 협의',
            '자원 공식 문의 진행',
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 15),
              child: Row(
                children: [
                  Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.gray400, width: 2),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(width: 15),
                  Text(t, style: pretendard(19, color: AppColors.gray800)),
                ],
              ),
            ),
          for (var i = 0; i < 4; i++)
            Container(
              height: 64,
              decoration: const BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: Color(0xFFD5D8DC), width: 2),
                ),
              ),
            ),
        ],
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
