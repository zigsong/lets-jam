import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
// ignore: depend_on_referenced_packages
import 'package:http/http.dart' as http;
// ignore: depend_on_referenced_packages
import 'package:http/testing.dart';
import 'package:lets_jam/controllers/notification_controller.dart';
import 'package:lets_jam/controllers/session_controller.dart';
import 'package:lets_jam/models/profile_model.dart';
import 'package:lets_jam/screens/concert_screen/concert_demo_posts.dart';
import 'package:lets_jam/screens/concert_screen/concert_screen.dart';
import 'package:lets_jam/screens/liked_screen/liked_screen.dart';
import 'package:lets_jam/screens/profile_screen/profile_posts_screen.dart';
import 'package:lets_jam/screens/profile_screen/profile_screen.dart';
import 'package:lets_jam/screens/profile_screen/profile_upload_screen.dart';
import 'package:lets_jam/utils/color_seed_enum.dart';
import 'package:lets_jam/widgets/post_thumbnail.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> initializeSupabase(WidgetTester tester, List<Uri> requests,
      {String posts = '[]', String notifications = '[]'}) async {
    SharedPreferences.setMockInitialValues({});
    await tester.runAsync(() async {
      await Supabase.initialize(
        url: 'https://test.example.invalid',
        anonKey: 'test-key',
        httpClient: MockClient((request) async {
          requests.add(request.url);
          final body = switch (request.url.pathSegments.last) {
            'posts' => posts,
            'notifications' => notifications,
            _ => '[]',
          };
          return http.Response(body, 200, request: request, headers: {
            'content-type': 'application/json; charset=utf-8',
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

  testWidgets('일반 사용자도 댓글 알림을 조회한다', (tester) async {
    final requests = <Uri>[];
    await initializeSupabase(tester, requests, notifications: '''
      [{
        "id": "notification-1",
        "created_at": "2026-12-15T00:00:00Z",
        "recipient_id": "signed-in",
        "type": "comment",
        "is_read": false
      }]
    ''');
    final session = Get.put(SessionController());
    final controller = Get.put(NotificationController());
    await tester.pump();
    expect(
        requests.where((url) => url.path.endsWith('/notifications')), isEmpty);

    session.user.value =
        ProfileModel.fromJson({'id': 'signed-in', 'nickname': '내프로필'});
    await tester.pumpAndSettle();

    expect(session.isDev.value, isFalse);
    expect(controller.notifications.single.type, 'comment');
    expect(controller.unreadCount, 1);
    session.user.value = null;
    await tester.pumpAndSettle();
    expect(controller.hasUnread, isFalse);
  });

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

  testWidgets('프로필에서 작성한 글을 별도 목록으로 열고 돌아온다', (tester) async {
    await initializeSupabase(tester, [], posts: '''
      [{
        "id": "post-1",
        "user_id": "signed-in",
        "created_at": "2026-11-20T00:00:00Z",
        "post_type": "findBand",
        "title": "작성한 테스트 글",
        "sessions": ["guitar"],
        "regions": [],
        "contact": "",
        "description": "",
        "tags": ["#합주"],
        "comment_count": [{"id": "comment-1"}]
      }]
    ''');
    Get.put(SessionController()).user.value =
        ProfileModel.fromJson({'id': 'signed-in', 'nickname': '내프로필'});

    await tester.pumpWidget(const MaterialApp(home: ProfileScreen()));
    await tester.pumpAndSettle();

    final link = find.text('작성한 글 (1)');
    expect(find.text('작성한 테스트 글'), findsNothing);
    await tester.ensureVisible(link);
    await tester.tap(link);
    await tester.pumpAndSettle();

    expect(find.byType(ProfilePostsScreen), findsOneWidget);
    expect(find.text('작성한 테스트 글'), findsOneWidget);
    expect(find.text('#합주'), findsOneWidget);
    expect(
        tester
            .widget<PostThumbnail>(find.byType(PostThumbnail))
            .post
            .replyCount,
        1);
    expect(find.byType(BottomAppBar), findsNothing);
    expect(tester.widget<BackButton>(find.byType(BackButton)).color,
        ColorSeed.boldOrangeStrong.color);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(link, findsOneWidget);
  });

  testWidgets('공연 탭을 켜면 내 프로필에서 찜 목록을 열고 돌아온다', (tester) async {
    await initializeSupabase(tester, []);
    final session = Get.put(SessionController());
    session.user.value = ProfileModel.fromJson({
      'id': 'signed-in',
      'nickname': '내프로필',
    });
    session.isLoggedIn.value = true;
    session.hasProfile.value = true;
    session.isDev.value = true;
    Get.put(NotificationController());

    await tester.pumpWidget(const MaterialApp(home: ProfileScreen()));
    await tester.pumpAndSettle();

    final likedLink = find.text('내가 찜한 글');
    expect(likedLink, findsNothing);

    session.setConcertTabEnabled(true);
    session.toggleConcertLike(concertDemoPosts.first);
    session.toggleConcertLike(concertDemoPosts.last);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(likedLink).dy,
        greaterThan(tester.getBottomLeft(find.text('작성한 글 (0)')).dy));
    await tester.ensureVisible(likedLink);
    await tester.tap(likedLink);
    await tester.pumpAndSettle();

    final likedScreen = find.byType(LikedScreen);
    expect(likedScreen, findsOneWidget);
    expect(find.text('밴드/멤버 구하기'), findsOneWidget);
    expect(find.text('합주실'), findsOneWidget);
    expect(find.byType(BottomAppBar), findsNothing);

    await tester.tap(find.text('공연'));
    await tester.pumpAndSettle();
    expect(find.text(concertDemoPosts.first.title), findsOneWidget);
    expect(find.text(concertDemoPosts.last.title), findsOneWidget);
    expect(find.text('모집 · 예시'), findsOneWidget);
    expect(find.text('홍보 · 예시'), findsOneWidget);
    await tester.tap(find.byTooltip('찜 취소').first);
    await tester.pumpAndSettle();
    expect(find.text(concertDemoPosts.last.title), findsNothing);
    expect(session.likedConcertPosts, [concertDemoPosts.first]);

    await tester.tap(
        find.descendant(of: likedScreen, matching: find.byType(BackButton)));
    await tester.pumpAndSettle();
    expect(likedScreen, findsNothing);
    expect(likedLink, findsOneWidget);
  });

  testWidgets('공연 화면은 제목, 설정과 공통 탭 이름을 표시한다', (tester) async {
    await initializeSupabase(tester, []);
    final session = Get.put(SessionController());
    session.user.value = ProfileModel.fromJson({
      'id': 'signed-in',
      'nickname': '내프로필',
    });
    session.hasProfile.value = true;
    session.isDev.value = true;
    session.setConcertTabEnabled(true);
    Get.put(NotificationController());

    await tester
        .pumpWidget(MaterialApp(home: ConcertScreen(posts: concertDemoPosts)));
    await tester.pumpAndSettle();

    expect(find.text('공연'), findsOneWidget);
    expect(find.bySemanticsLabel('설정'), findsOneWidget);
    expect(find.text('우리 공연 홍보'), findsOneWidget);
    expect(find.text('공연 밴드 모집'), findsOneWidget);
    expect(find.text('열대야'), findsOneWidget);
    await tester.tap(find.byTooltip('찜하기').first);
    await tester.pumpAndSettle();
    expect(session.likedConcertPosts, [concertDemoPosts.first]);
    expect(find.byType(BottomSheet), findsNothing);

    await tester.tap(find.text('열대야'));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.text(concertDemoPosts.first.description), findsOneWidget);
    expect(find.text('공연'), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.text('공연 밴드 모집'));
    await tester.pumpAndSettle();
    final recruitment =
        concertDemoPosts.firstWhere((post) => post.role != null);
    await tester.tap(find.text(recruitment.title));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.text(recruitment.description), findsOneWidget);
    expect(find.text('공연'), findsNothing);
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
