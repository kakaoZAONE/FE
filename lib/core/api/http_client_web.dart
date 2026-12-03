import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import 'http_types.dart';

/// 브라우저 fetch로 요청을 보낸다.
///
/// 백엔드는 쿠키(게스트 토큰 · 로그인 세션)로 사용자를 구분하므로
/// API 요청은 credentials: 'include'로 보낸다. S3 업로드처럼 다른 출처로
/// 파일을 올릴 때는 [withCredentials]를 false로 둔다.
Future<HttpResult> sendHttp(
  String method,
  Uri url, {
  Map<String, String> headers = const {},
  Object? body,
  bool withCredentials = true,
}) async {
  final jsHeaders = web.Headers();
  headers.forEach((name, value) => jsHeaders.append(name, value));

  JSAny? jsBody;
  if (body is String) {
    jsBody = body.toJS;
  } else if (body is Uint8List) {
    jsBody = body.toJS;
  }

  final init = web.RequestInit(
    method: method,
    headers: jsHeaders,
    body: jsBody,
    credentials: withCredentials ? 'include' : 'omit',
  );
  final response = await web.window.fetch(url.toString().toJS, init).toDart;
  final text = (await response.text().toDart).toDart;
  return HttpResult(response.status, text);
}
