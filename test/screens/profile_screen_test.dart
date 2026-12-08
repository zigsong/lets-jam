import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
// ignore: depend_on_referenced_packages
import 'package:http/http.dart' as http;
// ignore: depend_on_referenced_packages
import 'package:http/testing.dart';
import 'package:lets_jam/controllers/session_controller.dart';
import 'package:lets_jam/models/profile_model.dart';
import 'package:lets_jam/screens/profile_screen/profile_screen.dart';
import 'package:lets_jam/screens/profile_screen/profile_upload_screen.dart';
import 'package:lets_jam/utils/color_seed_enum.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> initializeSupabase(
      WidgetTester tester, List<Uri> requests) async {
    SharedPreferences.setMockInitialValues({});
    await tester.runAsync(() async {
      await Supabase.initialize(
        url: 'https://test.example.invalid',
        anonKey: 'test-key',
        httpClient: MockClient((request) async {
          requests.add(request.url);
          return http.Response('[]', 200, request: request, headers: {
            'content-type': 'application/json',
          });
        }),
        authOptions: const FlutterAuthClientOptions(
          localStorage: EmptyLocalStorage(),
          detectSessionInUri: false,
        ),
      );
    });
    addTearDown(() async {
      Get.reset();
      await Supabase.instance.dispose();
    });
  }

  testWidgets('삭제된 작성자 프로필에서 닫기만 제공하고 이전 화면으로 돌아간다', (tester) async {
    final requests = <Uri>[];
    await initializeSupabase(tester, requests);
    Get.put(SessionController()).user.value = ProfileModel.fromJson({
      'id': 'signed-in',
      'nickname': '내프로필',
    });

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(builder: (context) {
          return TextButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => const ProfileScreen(profileId: 'deleted'),
            )),
            child: const Text('작성자 프로필'),
          );
        }),
      ),
    ));

    await tester.tap(find.text('작성자 프로필'));
    await tester.pumpAndSettle();

    expect(find.text('삭제된 프로필입니다'), findsOneWidget);
    expect(find.text('닫기'), findsOneWidget);
    expect(find.text('취소'), findsNothing);
    expect(find.text('확인'), findsNothing);
    expect(find.text('내프로필'), findsNothing);
    expect(requests.map((url) => url.path), ['/rest/v1/profiles']);

    await tester.tap(find.text('닫기'));
    await tester.pumpAndSettle();
    expect(find.text('작성자 프로필'), findsOneWidget);
    expect(find.byType(ProfileScreen), findsNothing);
  });

  testWidgets('저장된 장르는 세션 아래에 표시된다', (tester) async {
    await initializeSupabase(tester, []);
    Get.put(SessionController()).user.value = ProfileModel.fromJson({
      'id': 'signed-in',
      'nickname': '내프로필',
      'sessions': ['guitar'],
      'genres': ['rock', 'rnbSoul'],
    });

    await tester.pumpWidget(const MaterialApp(home: ProfileScreen()));
    await tester.pumpAndSettle();

    final session = find.text('기타');
    final genres = find.text('좋아하는 장르');
    expect(genres, findsOneWidget);
    expect(find.text('록'), findsOneWidget);
    expect(find.text('R&B/소울'), findsOneWidget);
    expect(tester.getTopLeft(genres).dy,
        greaterThan(tester.getBottomLeft(session).dy));
  });

  testWidgets('장르가 없는 기존 프로필도 장르를 선택할 수 있다', (tester) async {
    await initializeSupabase(tester, []);
    final profile = ProfileModel.fromJson({
      'id': 'signed-in',
      'nickname': '내프로필',
      'sessions': ['guitar'],
      'genres': null,
      'contact': 'https://example.invalid',
    });
    Get.put(SessionController()).user.value = profile;

    await tester
        .pumpWidget(MaterialApp(home: ProfileUploadScreen(profile: profile)));
    await tester.pumpAndSettle();

    final genre = find.text('록');
    await tester.ensureVisible(genre);
    await tester.pumpAndSettle();

    final chip = find
        .ancestor(of: genre, matching: find.byType(AnimatedContainer))
        .first;
    BoxDecoration decoration() =>
        tester.widget<AnimatedContainer>(chip).decoration! as BoxDecoration;
    expect(decoration().color, Colors.white);

    await tester.tap(genre);
    await tester.pumpAndSettle();
    expect(decoration().color, ColorSeed.boldOrangeStrong.color);
  });
}
