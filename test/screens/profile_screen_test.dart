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
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('삭제된 작성자 프로필에서 닫기만 제공하고 이전 화면으로 돌아간다', (tester) async {
    final requests = <Uri>[];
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
}
