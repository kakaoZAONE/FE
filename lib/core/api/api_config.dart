/// API 주소 설정
///
/// 빌드할 때 `--dart-define=API_BASE_URL=http://localhost:8080` 처럼 넣는다.
/// `/`이면 같은 주소의 /api로 보낸다 (Vercel이 백엔드로 전달, vercel.json).
/// 값이 없으면 백엔드 없이 화면을 확인할 수 있도록 Mock 데이터를 쓴다.
abstract final class ApiConfig {
  static const baseUrl = String.fromEnvironment('API_BASE_URL');

  static bool get useMock => baseUrl.isEmpty;

  static Uri uri(String path, [Map<String, String>? query]) {
    final base = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    final uri = Uri.parse('$base$path');
    return query == null || query.isEmpty
        ? uri
        : uri.replace(queryParameters: query);
  }
}
