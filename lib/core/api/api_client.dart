import 'dart:convert';
import 'dart:typed_data';

import 'api_config.dart';
import 'http_client.dart';

/// API 실패 — 서버 공통 봉투의 code · message를 그대로 담는다.
class ApiException implements Exception {
  const ApiException({
    required this.status,
    required this.code,
    required this.message,
    this.result,
  });

  /// HTTP 상태 코드 (네트워크 오류는 0)
  final int status;
  final String code;
  final String message;
  final Object? result;

  bool get isUnauthorized => status == 401;

  static const network = ApiException(
    status: 0,
    code: 'NETWORK_ERROR',
    message: '서버에 연결하지 못했어요. 잠시 후 다시 시도해 주세요.',
  );

  @override
  String toString() => 'ApiException($status, $code, $message)';
}

/// 자원도감 백엔드 공통 요청
///
/// 응답 봉투 `{ isSuccess, code, message, result }`에서 result만 돌려준다.
class ApiClient {
  const ApiClient();

  Future<Object?> get(String path, {Map<String, String>? query}) =>
      _send('GET', path, query: query);

  Future<Object?> post(
    String path, {
    Object? json,
    Map<String, String> headers = const {},
  }) => _send('POST', path, json: json, headers: headers);

  Future<Object?> patch(String path, {Object? json}) =>
      _send('PATCH', path, json: json);

  Future<Object?> delete(String path) => _send('DELETE', path);

  /// presigned URL(또는 로컬 저장소)로 파일 원본을 올린다.
  Future<void> putFile(String url, Uint8List bytes, String contentType) async {
    final HttpResult res;
    try {
      res = await sendHttp(
        'PUT',
        Uri.parse(url),
        headers: {'Content-Type': contentType},
        body: bytes,
        withCredentials: false,
      );
    } catch (_) {
      throw ApiException.network;
    }
    if (res.status < 200 || res.status >= 300) {
      throw ApiException(
        status: res.status,
        code: 'UPLOAD_FAILED',
        message: '사진을 올리지 못했어요. 다시 시도해 주세요.',
      );
    }
  }

  Future<Object?> _send(
    String method,
    String path, {
    Map<String, String>? query,
    Object? json,
    Map<String, String> headers = const {},
  }) async {
    final HttpResult res;
    try {
      res = await sendHttp(
        method,
        ApiConfig.uri(path, query),
        headers: {
          'Accept': 'application/json',
          if (json != null) 'Content-Type': 'application/json',
          ...headers,
        },
        body: json == null ? null : jsonEncode(json),
      );
    } catch (_) {
      throw ApiException.network;
    }

    Map<String, dynamic>? envelope;
    if (res.body.isNotEmpty) {
      try {
        final decoded = jsonDecode(res.body);
        if (decoded is Map<String, dynamic>) envelope = decoded;
      } catch (_) {
        envelope = null;
      }
    }

    final ok = res.status >= 200 && res.status < 300;
    if (ok && (envelope == null || envelope['isSuccess'] != false)) {
      return envelope?['result'];
    }
    throw ApiException(
      status: res.status,
      code: envelope?['code'] as String? ?? 'HTTP_${res.status}',
      message:
          envelope?['message'] as String? ??
          '요청을 처리하지 못했어요. 잠시 후 다시 시도해 주세요.',
      result: envelope?['result'],
    );
  }
}
