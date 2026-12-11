import 'dart:math';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lets_jam/controllers/session_controller.dart';
import 'package:lets_jam/screens/profile_screen/profile_screen.dart';
import 'package:lets_jam/screens/explore_screen/explore_screen.dart';
import 'package:lets_jam/screens/liked_screen/liked_screen.dart';
import 'package:lets_jam/screens/concert_screen/concert_compose_screen.dart';
import 'package:lets_jam/screens/concert_screen/concert_demo_posts.dart';
import 'package:lets_jam/screens/concert_screen/concert_screen.dart';
import 'package:lets_jam/screens/studio_screen/studio_screen.dart';
import 'package:lets_jam/models/post_model.dart';
import 'package:lets_jam/screens/post_detail_screen/post_detail_screen.dart';
import 'package:lets_jam/screens/upload_screen/post_form_screen.dart';
import 'package:lets_jam/screens/upload_screen/upload_post_screen.dart';
import 'package:lets_jam/utils/analytics.dart';
import 'package:lets_jam/utils/auth_guard.dart';
import 'package:lets_jam/utils/color_seed_enum.dart';
import 'package:lets_jam/utils/navigation.dart';
import 'package:lets_jam/widgets/bottom_app_bar_item.dart';

class DefaultNavigation extends StatefulWidget {
  final int? fromIndex;
  const DefaultNavigation({super.key, this.fromIndex});

  @override
  State<DefaultNavigation> createState() => _DefaultNavigationState();
}

class _DefaultNavigationState extends State<DefaultNavigation> {
  final _sessionController = Get.find<SessionController>();
  int _selectedIndex = 0;
  final bool _isBottomSheetOpen = false;
  PostTypeEnum _writePostType = PostTypeEnum.findBand;
  void Function(PostTypeEnum)? _switchExploreTab;

  late final List<Widget> _widgetOptions;
  ConcertPostType _concertPostType = ConcertPostType.promotion;

  @override
  void initState() {
    super.initState();

    _selectedIndex = widget.fromIndex ?? 0;
    final tabNames = [
      'Home',
      'Studio',
      _sessionController.isConcertTabEnabled ? 'Concert' : 'Liked',
    ];
    Analytics.logScreen(
      _selectedIndex < tabNames.length ? tabNames[_selectedIndex] : 'Home',
    );
    _widgetOptions = <Widget>[
      ExploreScreen(
        onSwitchTabRegister: (fn) {
          _switchExploreTab = fn;
        },
        onTabChanged: (type) {
          _writePostType = type;
        },
      ),
      const StudioScreen(),
      const LikedScreen(),
    ];
  }

  void _onHomeButtonTapped() {
    Analytics.logScreen('Home');
    setState(() {
      _selectedIndex = 0;
    });
  }

  void _onPracticeRoomButtonTapped() {
    Analytics.logScreen('Studio');
    setState(() {
      _selectedIndex = 1;
    });
  }

  void _onSecondTabTapped(bool showConcert) {
    Analytics.logScreen(showConcert ? 'Concert' : 'Liked');
    setState(() {
      _selectedIndex = 2;
    });
  }

  void _onProfileButtonTapped() {
    requireAuthAndProfile(context, onAuthorized: () {
      Navigator.of(context).push(
        MaterialPageRoute(
          settings: const RouteSettings(name: 'ProfileScreen'),
          builder: (_) => const ProfileScreen(),
        ),
      );
    });
  }

  Future<void> _writeConcertPost() async {
    final profileId = _sessionController.user.value?.id;
    if (profileId == null) return;
    final post = await pushScreen<ConcertPost>(
      context,
      const ConcertComposeScreen(),
    );
    if (!mounted ||
        post == null ||
        _sessionController.user.value?.id != profileId) {
      return;
    }
    setState(() => _concertPostType = post.type);
    _sessionController.addConcertPost(post);
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() => _buildNavigation(_sessionController.isConcertTabEnabled));
  }

  Widget _buildNavigation(bool showConcert) {
    final concertPosts = [
      ..._sessionController.concertPosts,
      ...concertDemoPosts,
    ];
    return Scaffold(
        body: Stack(children: [
          Positioned.fill(
              child: Center(
            child: showConcert && _selectedIndex == 2
                ? ConcertScreen(
                    posts: concertPosts,
                    initialType: _concertPostType,
                  )
                : _widgetOptions.elementAt(_selectedIndex),
          )),
        ]),
        bottomNavigationBar: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            Container(
              decoration: BoxDecoration(
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 12,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: BottomAppBar(
                padding:
                    const EdgeInsets.symmetric(vertical: 10, horizontal: 32),
                height: 66,
                color: Colors.white,
                child: Row(
                  mainAxisSize: MainAxisSize.max,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    BottomAppBarItem(
                        isActive: _selectedIndex == 0,
                        defaultIcon: Image.asset(
                            'assets/icons/bottom_nav/home_default.png'),
                        activeIcon: Image.asset(
                            'assets/icons/bottom_nav/home_active.png'),
                        label: '홈',
                        onPressed: _onHomeButtonTapped),
                    BottomAppBarItem(
                        isActive: _selectedIndex == 2,
                        defaultIcon: showConcert
                            ? Icon(Icons.music_note,
                                color: ColorSeed.meticulousGrayMedium.color)
                            : Image.asset(
                                'assets/icons/bottom_nav/like_default.png'),
                        activeIcon: showConcert
                            ? Icon(Icons.music_note,
                                color: ColorSeed.boldOrangeMedium.color)
                            : Image.asset(
                                'assets/icons/bottom_nav/like_active.png'),
                        label: showConcert ? '공연' : '찜',
                        onPressed: () => _onSecondTabTapped(showConcert)),
                    BottomAppBarItem(
                        isActive: _selectedIndex == 1,
                        defaultIcon: Image.asset(
                            'assets/icons/bottom_nav/studio_default.png'),
                        activeIcon: Image.asset(
                            'assets/icons/bottom_nav/studio_active.png'),
                        label: '합주실',
                        onPressed: _onPracticeRoomButtonTapped),
                    BottomAppBarItem(
                        isActive: false,
                        defaultIcon: Image.asset(
                            'assets/icons/bottom_nav/profile_default.png'),
                        activeIcon: Image.asset(
                            'assets/icons/bottom_nav/profile_active.png'),
                        label: '프로필',
                        onPressed: _onProfileButtonTapped),
                    Semantics(
                      label: '게시글 추가 버튼',
                      button: true,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: BottomAppBarItem(
                            isActive: _selectedIndex == 3,
                            defaultIcon: const SizedBox.shrink(),
                            activeIcon: const SizedBox.shrink(),
                            label: '글쓰기',
                            onPressed: () {}),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
                top: -24,
                // 하단 바 여백 32 + 글쓰기 여백 12 + 아이콘 중심 14 - 버튼 반폭 32.
                right: 26,
                child: SizedBox(
                  width: 64,
                  height: 64,
                  child: Padding(
                    padding: const EdgeInsets.all(4.0),
                    child: GestureDetector(
                      behavior: HitTestBehavior.translucent, // 빈
                      onTap: () {
                        requireAuthAndProfile(context, onAuthorized: () {
                          if (showConcert && _selectedIndex == 2) {
                            _writeConcertPost();
                            return;
                          }
                          Navigator.of(context)
                              .push(
                            MaterialPageRoute(
                              settings:
                                  const RouteSettings(name: 'UploadPostScreen'),
                              builder: (context) =>
                                  UploadPostScreen(postType: _writePostType),
                            ),
                          )
                              .then((result) {
                            if (!mounted) return;
                            if (result is CreatedPostResult) {
                              // 작성한 타입으로 탐색 탭을 전환해두고,
                              // 방금 만든 글의 상세 화면으로 이동
                              _switchExploreTab?.call(result.postType);
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  settings: const RouteSettings(
                                      name: 'PostDetailScreen'),
                                  builder: (_) => PostDetailScreen(
                                    postId: result.postId,
                                    userId: result.userId,
                                  ),
                                ),
                              );
                            }
                          });
                        });
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          color: ColorSeed.boldOrangeStrong.color,
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Transform.rotate(
                              angle: _isBottomSheetOpen ? 45 * pi / 180 : 0,
                              child: SizedBox(
                                  width: 28,
                                  height: 28,
                                  child: Image.asset(
                                      'assets/icons/bottom_nav/add_white.png'))),
                        ),
                      ),
                    ),
                  ),
                ))
          ],
        ));
  }
}
