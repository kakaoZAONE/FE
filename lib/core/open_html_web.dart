import 'dart:js_interop';

import 'package:web/web.dart' as web;

bool openHtmlDocument(String html) {
  final blob = web.Blob(
    <JSAny>[html.toJS].toJS,
    web.BlobPropertyBag(type: 'text/html;charset=utf-8'),
  );
  final url = web.URL.createObjectURL(blob);
  final opened = web.window.open(url, '_blank');
  return opened != null;
}
