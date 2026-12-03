import 'http_types.dart';

/// 웹이 아닌 환경(테스트 등)에서는 실제 요청을 보내지 않는다.
Future<HttpResult> sendHttp(
  String method,
  Uri url, {
  Map<String, String> headers = const {},
  Object? body,
  bool withCredentials = true,
}) async {
  throw UnsupportedError('웹 환경에서만 API를 호출할 수 있어요.');
}
