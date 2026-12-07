import 'package:flutter/material.dart';

import '../data/local_samples.dart';
import '../features/auth/signup_page.dart';
import '../features/history/history_page.dart';
import '../features/register/register_page.dart';
import '../features/result/result_page.dart';
import '../features/sample/sample_page.dart';
import '../pages/about/about_page.dart';
import '../pages/guide/guide_page.dart';
import '../pages/home/home_page.dart';
import '../pages/policy/data_policy_page.dart';

/// 웹 주소(path) 기반 라우팅.
///
/// 브라우저 주소창·뒤로가기·새로고침이 일반 웹사이트처럼 동작하도록
/// 화면마다 고정 경로를 둔다.
abstract final class AppRoutes {
  static const home = '/';
  static const samples = '/samples';
  static const guide = '/guide';
  static const about = '/about';
  static const dataPolicy = '/data-policy';
  static const signup = '/signup';

  /// 예전 '서비스 안내' 주소 — 지금은 이용 안내의 데이터 안내 섹션으로 보낸다 (Figma v4 메모)
  static const serviceInfo = '/service-info';

  /// 이용 안내 · 이용 및 AI·데이터 처리 안내 섹션 (회원가입 · B3 동의의 '자세한 내용')
  static const guideData = '$guide?section=data';
  static const register = '/register';
  static const history = '/my/history';
  static const my = '/my';

  /// 샘플 상세: /samples/<id>
  static String samplePath(String id) => '$samples/$id';

  /// 샘플 놀이 장면: /samples/<id>/scenes
  static String sampleScenesPath(String id) => '$samples/$id/scenes';

  /// 등록한 소재로 새 탐색: /register?material=<id>
  static String registerWithMaterial(int materialId) =>
      '$register?material=$materialId';

  /// 탐색 결과: /result/<explorationId>
  static String resultPath(String id) => '/result/$id';

  /// 내 탐색 기록 소재 상세: /my/history/<materialId>
  static String historyPath(String id) => '$history/$id';

  static Route<void> onGenerateRoute(RouteSettings settings) {
    final uri = Uri.tryParse(settings.name ?? '') ?? Uri();
    final path = _normalize(settings.name);
    final segments = path.split('/').where((s) => s.isNotEmpty).toList();

    Widget? page;
    if (segments.length >= 3 &&
        segments[0] == 'my' &&
        segments[1] == 'history') {
      final id = int.tryParse(segments[2]);
      if (id != null) page = HistoryDetailPage(materialId: id);
    } else if (segments.length == 2 && segments[0] == 'result') {
      final id = int.tryParse(segments[1]);
      if (id != null) page = ResultPage(explorationId: id);
    } else if (segments.isNotEmpty && segments[0] == 'samples') {
      final id = segments.length > 1 ? segments[1] : LocalSamples.all.first.id;
      page = SamplePage(
        sampleId: id,
        showScenes: segments.length > 2 && segments[2] == 'scenes',
      );
    } else if (path == guide || path == serviceInfo) {
      page = GuidePage(
        focusData:
            path == serviceInfo || uri.queryParameters['section'] == 'data',
      );
    } else if (path == register) {
      page = RegisterPage(
        materialId: int.tryParse(uri.queryParameters['material'] ?? ''),
      );
    }

    page ??= switch (path) {
      about => const AboutPage(),
      dataPolicy => const DataPolicyPage(),
      signup => const SignupPage(),
      history => const HistoryPage(),
      my => const HistoryPage(),
      // 알 수 없는 주소는 메인으로
      _ => const HomePage(),
    };
    return _page(page, settings);
  }

  /// 일반 웹사이트처럼 애니메이션 없이 바로 화면을 바꾼다.
  static Route<void> _page(Widget page, RouteSettings settings) =>
      PageRouteBuilder<void>(
        settings: settings,
        pageBuilder: (_, _, _) => page,
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
      );

  /// '/samples/' · '/samples?x=1' 처럼 들어와도 같은 화면으로 본다.
  static String _normalize(String? name) {
    if (name == null || name.isEmpty) return home;
    var path = Uri.tryParse(name)?.path ?? name;
    if (path.length > 1 && path.endsWith('/')) {
      path = path.substring(0, path.length - 1);
    }
    return path.isEmpty ? home : path;
  }
}
