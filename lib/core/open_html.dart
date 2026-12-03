import 'open_html_stub.dart' if (dart.library.js_interop) 'open_html_web.dart'
    as impl;

/// HTML 문서를 새 탭으로 연다. (PDF 리포트 — 새 탭에서 인쇄 창이 열린다)
/// 웹이 아니면 false.
bool openHtmlDocument(String html) => impl.openHtmlDocument(html);
