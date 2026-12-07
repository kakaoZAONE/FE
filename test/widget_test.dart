import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kakaozaone_fe/app/app_routes.dart';
import 'package:kakaozaone_fe/data/models.dart';
import 'package:kakaozaone_fe/data/session_cache.dart';
import 'package:kakaozaone_fe/data/zaone_api.dart';
import 'package:kakaozaone_fe/features/auth/auth_state.dart';
import 'package:kakaozaone_fe/features/history/history_page.dart';
import 'package:kakaozaone_fe/features/register/register_page.dart';
import 'package:kakaozaone_fe/features/result/result_page.dart';
import 'package:kakaozaone_fe/features/sample/sample_page.dart';
import 'package:kakaozaone_fe/main.dart';
import 'package:kakaozaone_fe/pages/home/home_page.dart';
import 'package:kakaozaone_fe/widgets/ui_kit.dart';

void setWindow(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Widget routed(String route) => MaterialApp(
  key: ValueKey(route),
  initialRoute: route,
  onGenerateRoute: AppRoutes.onGenerateRoute,
);

void main() {
  setUp(() {
    ZaoneApi.instance = MockZaoneApi(delay: Duration.zero);
  });

  testWidgets('헤더의 샘플로 탐색하기 메뉴가 샘플 화면을 연다', (tester) async {
    setWindow(tester, const Size(1440, 4000));
    await tester.pumpWidget(const MyApp());
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('샘플로 탐색하기').first);
    await tester.pumpAndSettle();

    expect(find.byType(SamplePage), findsOneWidget);
    expect(find.text('종이관은 이렇게 등록했어요'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('히어로의 내 소재로 탐색하기 버튼이 등록 화면을 연다', (tester) async {
    setWindow(tester, const Size(1440, 2000));
    await tester.pumpWidget(const MyApp());
    await tester.tap(find.text('내 소재로 탐색하기').first);
    await tester.pumpAndSettle();

    expect(find.byType(RegisterPage), findsOneWidget);
    expect(find.text('소재 사진을 올려 주세요'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('주소로 바로 들어와도 해당 화면이 열리고, 모르는 주소는 메인으로 간다', (
    tester,
  ) async {
    setWindow(tester, const Size(1440, 4000));
    await tester.pumpWidget(routed('/samples/zipper-scraps/scenes'));
    await tester.pumpAndSettle();
    expect(find.byType(SamplePage), findsOneWidget);
    expect(find.text('지퍼 자투리'), findsWidgets);

    await tester.pumpWidget(routed('/register'));
    await tester.pumpAndSettle();
    expect(find.byType(RegisterPage), findsOneWidget);
    expect(find.text('소재 사진을 올려 주세요'), findsOneWidget);

    await tester.pumpWidget(routed('/my/history'));
    await tester.pumpAndSettle();
    expect(find.byType(HistoryPage), findsOneWidget);

    await tester.pumpWidget(routed('/nope'));
    await tester.pumpAndSettle();
    expect(find.byType(HomePage), findsOneWidget);
  });

  testWidgets('로그인을 누르면 로그인 창이 뜨고 취소로 닫힌다', (tester) async {
    setWindow(tester, const Size(1440, 2000));
    await tester.pumpWidget(const MyApp());
    await tester.tap(find.text('Log in'));
    await tester.pumpAndSettle();
    expect(find.text('회사 이메일'), findsOneWidget);

    await tester.tap(find.text('취소'));
    await tester.pumpAndSettle();
    expect(find.text('회사 이메일'), findsNothing);
  });

  test('회원가입 입력 검증 문구가 Figma D2-2와 같다', () async {
    final auth = AuthState.instance;
    expect(
      (await auth.signUp(
        companyName: '자원',
        email: 'wrong',
        password: 'abc12345',
        passwordConfirm: 'abc12345',
      ))?.message,
      '이메일 형식을 확인해 주세요',
    );
    expect(
      (await auth.signUp(
        companyName: '자원',
        email: 'a@b.co',
        password: '12345678',
        passwordConfirm: '12345678',
      ))?.message,
      '영문, 숫자 포함 8자 이상 입력해 주세요',
    );
    expect(
      (await auth.signUp(
        companyName: '자원',
        email: 'a@b.co',
        password: 'abc12345',
        passwordConfirm: 'abc12346',
      ))?.message,
      '비밀번호가 일치하지 않아요',
    );
  });

  test('소재 정보는 백엔드 형식으로 보낸다', () {
    final form = MaterialForm(
      name: '종이관',
      previousUse: '원단을 감는 데 쓰여요',
      materialTypes: {'기타'},
      materialTypeOther: '코르크',
    );
    final json = form.toJson();
    expect(json['description'], '원단을 감는 데 쓰여요');
    expect(json['materialTypes'], ['기타']);
    expect(json['materialTypeOther'], '코르크');
    expect(json.containsKey('color'), isFalse);
  });

  test('조사는 받침에 따라 붙는다', () {
    expect(josa('종이관', '은', '는'), '종이관은');
    expect(josa('지퍼 자투리', '은', '는'), '지퍼 자투리는');
  });

  for (final width in [390.0, 1024.0, 1440.0, 1920.0]) {
    for (final route in [
      '/',
      '/samples',
      '/samples/paper-tube/scenes',
      '/register',
      '/signup',
      '/guide',
    ]) {
      testWidgets('폭 ${width.toInt()}px 에서 $route 화면이 넘치지 않는다', (
        tester,
      ) async {
        setWindow(tester, Size(width, 3000));
        await tester.pumpWidget(routed(route));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('실패한 장면이 남아 있으면 결과 화면의 저장 버튼이 꺼진다', (tester) async {
    setWindow(tester, const Size(1440, 4000));
    final api = ZaoneApi.instance;
    // Mock API의 Future.delayed는 실제 시간으로 돌려야 끝난다.
    final e = (await tester.runAsync(() async {
      final materialId = await api.registerMaterial(
        const [],
        MaterialForm(name: '종이관', previousUse: '원단 심'),
      );
      return api.createExploration(materialId);
    }))!;
    e.replaceScene(
      PlayScene(type: SceneType.combine, status: 'FAILED'),
    );
    SessionCache.putExploration(e);

    await tester.pumpWidget(routed(AppRoutes.resultPath('${e.id}')));
    await tester.pumpAndSettle();

    final save = tester.widget<BoxButton>(
      find.widgetWithText(BoxButton, '저장하기'),
    );
    expect(save.onPressed, isNull);
    expect(find.text('만들지 못한 장면을 다시 생성한 뒤 저장할 수 있어요'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('놀이 장면 3개가 다 만들어지면 바로 결과 화면(C1)으로 넘어간다', (tester) async {
    setWindow(tester, const Size(1440, 4000));
    final api = ZaoneApi.instance;
    final materialId = (await tester.runAsync(
      () => api.registerMaterial(
        const [],
        MaterialForm(name: '종이관', previousUse: '원단 심'),
      ),
    ))!;

    await tester.pumpWidget(
      routed(AppRoutes.registerWithMaterial(materialId)),
    );
    await tester.pumpAndSettle();

    expect(find.byType(ResultPage), findsOneWidget);
    expect(find.byType(RegisterPage), findsNothing);
    expect(find.text('놀이 장면 3가지를 완성했어요!'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
