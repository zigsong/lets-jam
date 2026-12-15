import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import 'package:lets_jam/models/profile_model.dart';
import 'package:lets_jam/screens/post_detail_screen/widgets/post_detail_author_info.dart';

void main() {
  testWidgets('시스템 뒤로가기는 문의 모달만 닫는다', (tester) async {
    final navigatorKey = GlobalKey<NavigatorState>();
    final router = GoRouter(
      navigatorKey: navigatorKey,
      routes: [
        GoRoute(
          path: '/',
          builder: (_, __) => Scaffold(
            body: PostDetailAuthorInfo(
              user: ProfileModel.fromJson({'id': 'author', 'nickname': '작성자'}),
              contact: 'test@example.com',
            ),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      GetMaterialApp(home: MaterialApp.router(routerConfig: router)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('문의하기'));
    await tester.pumpAndSettle();
    expect(find.text('연락처 복사하기'), findsOneWidget);
    expect(navigatorKey.currentState!.canPop(), isTrue);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('연락처 복사하기'), findsNothing);
    expect(find.text('문의하기'), findsOneWidget);
  });
}
