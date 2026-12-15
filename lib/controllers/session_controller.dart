import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:lets_jam/controllers/push_notification_controller.dart';
import 'package:lets_jam/models/concert_post.dart';
import 'package:lets_jam/models/profile_model.dart';
import 'package:lets_jam/screens/terms_agreement_screen.dart';
import 'package:lets_jam/utils/analytics.dart';
import 'package:lets_jam/utils/image_utils.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SessionController extends GetxController {
  final supabase = Supabase.instance.client;

  /// 쨈 사용자
  var user = Rx<ProfileModel?>(null);

  /// supabase auth 로그인 여부
  var isLoggedIn = false.obs;

  /// 쨈 프로필 등록 여부
  var hasProfile = false.obs;

  /// 프로토타입/미배포 기능 접근 권한 (dev_testers allowlist 기반).
  /// 프로필과 분리된 테이블이라 프로필 삭제/재생성과 무관하게 유지된다.
  var isDev = false.obs;
  final _concertTabEnabled = false.obs;
  final _concertPostsByProfile = <String, List<ConcertPost>>{}.obs;
  final _likedConcertPostsByProfile = <String, List<ConcertPost>>{}.obs;

  List<ConcertPost> get concertPosts {
    final profileId = user.value?.id;
    if (profileId == null) return const <ConcertPost>[];
    return _concertPostsByProfile[profileId] ?? const <ConcertPost>[];
  }

  void addConcertPost(ConcertPost post) {
    final profileId = user.value?.id;
    if (profileId == null || !isConcertTabEnabled) return;
    _concertPostsByProfile[profileId] =
        List.unmodifiable([post, ...concertPosts]);
  }

  List<ConcertPost> get likedConcertPosts {
    final profileId = user.value?.id;
    if (profileId == null) return const <ConcertPost>[];
    return _likedConcertPostsByProfile[profileId] ?? const <ConcertPost>[];
  }

  void toggleConcertLike(ConcertPost post) {
    final profileId = user.value?.id;
    if (profileId == null || !isConcertTabEnabled) return;

    final liked = likedConcertPosts;
    _likedConcertPostsByProfile[profileId] = List.unmodifiable(
      liked.contains(post)
          ? liked.where((item) => item != post)
          : [post, ...liked],
    );
  }

  bool get isConcertTabEnabled =>
      isDev.value && hasProfile.value && _concertTabEnabled.value;

  void setConcertTabEnabled(bool enabled) {
    _concertTabEnabled.value = isDev.value && hasProfile.value && enabled;
  }

  /// dev_testers allowlist에 auth 유저 id가 있는지 조회해 [isDev]를 갱신한다.
  Future<void> _loadDevTesterFlag(String userId) async {
    try {
      final rows = await supabase
          .from('dev_testers')
          .select('user_id')
          .eq('user_id', userId);
      isDev.value = rows.isNotEmpty;
    } catch (e) {
      debugPrint('테스터 여부 조회 에러: $e');
      isDev.value = false;
    }
  }

  @override
  void onInit() async {
    super.onInit();
    await loadUser();
    _listenAuthState();
  }

  void _listenAuthState() {
    supabase.auth.onAuthStateChange.listen((data) async {
      final AuthChangeEvent event = data.event;
      final sbUser = data.session?.user;

      if (event == AuthChangeEvent.signedIn && sbUser != null) {
        isLoggedIn.value = true;
        _loadDevTesterFlag(sbUser.id);

        final method = sbUser.appMetadata['provider']?.toString() ?? 'unknown';
        if (_isNewSignUp(sbUser)) {
          Analytics.signUp(method);
        } else {
          Analytics.login(method);
        }

        try {
          final jamUser =
              await supabase.from('profiles').select().eq('id', sbUser.id);

          if (jamUser.isNotEmpty) {
            user.value = ProfileModel.fromJson(jamUser[0]);
            user.refresh();
            hasProfile.value = true;
          } else {
            final consents = await supabase
                .from('user_consents')
                .select()
                .eq('user_id', sbUser.id);
            if (consents.isEmpty) {
              Get.to(() => TermsAgreementScreen(user: sbUser));
            }
            // 동의 기록 있으면 TermsAgreementScreen 스킵, 홈으로
          }
        } catch (e) {
          debugPrint("프로필 조회 에러: $e");
        }
      }
    });
  }

  /// 최초 가입 여부. 계정 생성 시각과 최근 로그인 시각이 거의 같으면 신규 가입으로 본다.
  bool _isNewSignUp(User sbUser) {
    final created = DateTime.tryParse(sbUser.createdAt);
    final lastSignIn = sbUser.lastSignInAt != null
        ? DateTime.tryParse(sbUser.lastSignInAt!)
        : null;
    if (created == null || lastSignIn == null) return false;
    return lastSignIn.difference(created).inSeconds.abs() < 5;
  }

  Future<void> loadUser() async {
    try {
      final session = supabase.auth.currentSession;
      if (session == null) return;

      final sessionUser = session.user;
      final data =
          await supabase.from('profiles').select().eq('id', sessionUser.id);

      isLoggedIn.value = true;
      _loadDevTesterFlag(sessionUser.id);

      if (data.isNotEmpty) {
        user.value = ProfileModel.fromJson(data[0]);
        user.refresh();
        hasProfile.value = true;
      } else {
        user.value = null;
        hasProfile.value = false;
      }

      /** TODO: 로컬 저장 */
      // final prefs = await SharedPreferences.getInstance();
      // await prefs.setString('user', jsonEncode(newUser.toJson()));
    } catch (e) {
      debugPrint("Error loading user: $e");
    }
  }

  Future<void> _signInWithOAuth(OAuthProvider provider) async {
    try {
      // 외부 브라우저 대신 인앱 Safari View Controller로 연다. (App Store 심사 4.0 대응)
      await supabase.auth.signInWithOAuth(
        provider,
        authScreenLaunchMode: LaunchMode.inAppBrowserView,
        redirectTo: 'io.supabase.letsjam://login-callback',
      );
    } on PlatformException catch (err) {
      debugPrint('로그인 에러: $err');
    }
  }

  Future<void> signInWithKakao() => _signInWithOAuth(OAuthProvider.kakao);

  String _generateNonce([int length = 32]) {
    const charset =
        '0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._';
    final random = Random.secure();
    return List.generate(length, (_) => charset[random.nextInt(charset.length)])
        .join();
  }

  String _sha256ofString(String input) {
    final bytes = utf8.encode(input);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  Future<void> signInWithApple() async {
    try {
      final rawNonce = _generateNonce();
      final nonce = _sha256ofString(rawNonce);

      final credential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
        nonce: nonce,
      );
      await supabase.auth.signInWithIdToken(
        provider: OAuthProvider.apple,
        idToken: credential.identityToken!,
        nonce: rawNonce,
      );
    } on SignInWithAppleAuthorizationException catch (e) {
      if (e.code != AuthorizationErrorCode.canceled) {
        debugPrint('Apple 로그인 에러: $e');
      }
    } catch (e) {
      debugPrint('Apple 로그인 에러: $e');
    }
  }

  Future<void> signUpWithEmail(String email, String password) async {
    await supabase.auth.signUp(email: email, password: password);
  }

  Future<void> signInWithEmail(String email, String password) async {
    await supabase.auth.signInWithPassword(email: email, password: password);
  }

  Future<void> signOut() async {
    try {
      // auth.signOut 이후에는 RLS로 토큰 삭제가 막히므로 먼저 제거한다.
      if (Get.isRegistered<PushNotificationController>()) {
        await Get.find<PushNotificationController>().removeToken();
      }

      await supabase.auth.signOut();

      user.value = null;
      isLoggedIn.value = false;
      hasProfile.value = false;
      isDev.value = false;
      _concertTabEnabled.value = false;
      _concertPostsByProfile.clear();
      _likedConcertPostsByProfile.clear();

      /** TODO: 로컬 저장 */
      // final prefs = await SharedPreferences.getInstance();
      // await prefs.remove('user');
    } catch (e) {
      debugPrint("Error clearing user: $e");
    }
  }

  Future<void> deleteAccount() async {
    final currentUser = user.value;

    if (currentUser != null) {
      try {
        final imagePaths = <String>[];

        if (currentUser.profileImage != null) {
          final path = extractStoragePath(currentUser.profileImage!);
          if (path != null) imagePaths.add(path);
        }

        for (final imageUrl in currentUser.backgroundImages ?? []) {
          final path = extractStoragePath(imageUrl);
          if (path != null) imagePaths.add(path);
        }

        imagePaths.addAll(await _fetchPostImagePaths(currentUser.id));

        if (imagePaths.isNotEmpty) {
          await supabase.storage.from('images').remove(imagePaths);
        }
      } catch (e) {
        debugPrint("스토리지 삭제 에러 (무시하고 계속): $e");
      }
    }

    await supabase.rpc('delete_user');

    user.value = null;
    isLoggedIn.value = false;
    hasProfile.value = false;
    isDev.value = false;
    _concertTabEnabled.value = false;
    _concertPostsByProfile.clear();
    _likedConcertPostsByProfile.clear();
  }

  Future<List<String>> _fetchPostImagePaths(String userId) async {
    final posts =
        await supabase.from('posts').select('images').eq('user_id', userId);
    return posts
        .expand<dynamic>((p) => (p['images'] as List<dynamic>?) ?? const [])
        .map((url) => extractStoragePath(url as String))
        .whereType<String>()
        .toList();
  }
}
