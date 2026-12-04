import 'package:flutter/foundation.dart';

import '../../core/api/api_client.dart';
import '../../data/models.dart';
import '../../data/session_cache.dart';
import '../../data/zaone_api.dart';

/// 회원가입 실패 — 어느 칸의 문제인지 함께 알려준다 (Figma D2-2 ① ~ ④)
enum SignupField { company, email, password, passwordConfirm, general }

class SignupError {
  const SignupError(this.field, this.message);

  final SignupField field;
  final String message;
}

/// 로그인 상태
///
/// 백엔드는 세션 쿠키로 로그인을 유지한다. 앱을 열 때 [restore]로
/// `/auth/me`를 불러 로그인 여부를 확인한다.
class AuthState extends ChangeNotifier {
  AuthState._();

  static final instance = AuthState._();

  AuthUser? _user;

  bool get isSignedIn => _user != null;
  AuthUser? get user => _user;
  String? get email => _user?.email;
  String? get name => _user?.companyName;

  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static bool isValidEmail(String value) =>
      _emailPattern.hasMatch(value.trim());

  /// 비밀번호 규칙: 영문 · 숫자 포함 8자 이상 (백엔드 8~64자)
  static bool isValidPassword(String value) =>
      value.length >= 8 &&
      value.length <= 64 &&
      RegExp(r'[A-Za-z]').hasMatch(value) &&
      RegExp(r'\d').hasMatch(value);

  Future<void> restore() async {
    try {
      _user = await ZaoneApi.instance.me();
    } catch (_) {
      _user = null;
    }
    notifyListeners();
  }

  /// 성공하면 null, 실패하면 오류 문구
  Future<String?> signIn({
    required String email,
    required String password,
  }) async {
    if (!isValidEmail(email)) return '이메일 형식을 확인해 주세요';
    if (password.isEmpty) return '비밀번호를 입력해 주세요';
    try {
      _user = await ZaoneApi.instance.login(email: email, password: password);
      SessionCache.clear();
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      return e.message;
    }
  }

  Future<SignupError?> signUp({
    required String companyName,
    required String email,
    required String password,
    required String passwordConfirm,
  }) async {
    if (companyName.trim().isEmpty) {
      return const SignupError(SignupField.company, '기업명을 입력해 주세요');
    }
    if (!isValidEmail(email)) {
      return const SignupError(SignupField.email, '이메일 형식을 확인해 주세요');
    }
    if (!isValidPassword(password)) {
      return const SignupError(
        SignupField.password,
        '영문, 숫자 포함 8자 이상 입력해 주세요',
      );
    }
    if (password != passwordConfirm) {
      return const SignupError(
        SignupField.passwordConfirm,
        '비밀번호가 일치하지 않아요',
      );
    }
    try {
      _user = await ZaoneApi.instance.signup(
        email: email,
        companyName: companyName,
        password: password,
        passwordConfirm: passwordConfirm,
      );
      SessionCache.clear();
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      final field = switch (e.code) {
        'EMAIL_ALREADY_REGISTERED' || 'INVALID_EMAIL_FORMAT' =>
          SignupField.email,
        'INVALID_PASSWORD' => SignupField.password,
        'PASSWORD_CONFIRM_MISMATCH' => SignupField.passwordConfirm,
        _ => SignupField.general,
      };
      return SignupError(field, e.message);
    }
  }

  /// 성공하면 null, 실패하면 오류 문구.
  ///
  /// 서버 세션이 이미 끝난 경우(401)만 로그아웃으로 보고, 네트워크 · 서버 오류면
  /// 화면도 로그인 상태를 유지해 서버와 어긋나지 않게 한다.
  Future<String?> signOut() async {
    try {
      await ZaoneApi.instance.logout();
    } on ApiException catch (e) {
      if (e.status != 401) {
        return '로그아웃하지 못했어요. 잠시 후 다시 시도해 주세요.';
      }
    }
    _user = null;
    SessionCache.clear(photos: true);
    notifyListeners();
    return null;
  }
}
