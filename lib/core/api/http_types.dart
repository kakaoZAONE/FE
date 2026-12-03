/// HTTP 응답 (상태 코드 + 본문 문자열)
class HttpResult {
  const HttpResult(this.status, this.body);

  final int status;
  final String body;
}
