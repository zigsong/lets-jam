import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lets_jam/controllers/session_controller.dart';
import 'package:lets_jam/screens/concert_screen/concert_post_card.dart';
import 'package:lets_jam/screens/liked_screen/liked_posts.dart';
import 'package:lets_jam/screens/liked_screen/liked_studios.dart';
import 'package:lets_jam/utils/color_seed_enum.dart';
import 'package:lets_jam/widgets/main_tab_header.dart';

class LikedScreen extends StatelessWidget {
  const LikedScreen({
    super.key,
    this.showBackButton = false,
    this.showConcertTab = false,
  });

  final bool showBackButton;
  final bool showConcertTab;

  @override
  Widget build(BuildContext context) {
    if (!showConcertTab) return _buildContent(false);
    final session = Get.find<SessionController>();
    return Obx(() => _buildContent(session.isConcertTabEnabled));
  }

  Widget _buildContent(bool includeConcertTab) {
    final tabLabels = ['밴드/멤버 구하기', '합주실', if (includeConcertTab) '공연'];
    final content = DefaultTabController(
      length: tabLabels.length,
      child: SafeArea(
        top: !showBackButton,
        child: Column(children: [
          if (!showBackButton) const MainTabHeader(title: '내가 찜한 글'),
          PreferredSize(
            preferredSize: const Size.fromHeight(36),
            child: TabBar(
              labelColor: ColorSeed.boldOrangeMedium.color,
              unselectedLabelColor: ColorSeed.meticulousGrayMedium.color,
              indicatorColor: ColorSeed.boldOrangeMedium.color,
              indicatorWeight: 2.0,
              indicatorSize: TabBarIndicatorSize.tab,
              tabs: [
                for (final label in tabLabels)
                  Container(
                    height: 36,
                    alignment: Alignment.center,
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(
            height: 24,
          ),
          Expanded(
            child: TabBarView(
              children: [
                const LikedPosts(),
                const LikedStudios(),
                if (includeConcertTab) const _LikedConcerts(),
              ],
            ),
          ),
        ]),
      ),
    );
    if (!showBackButton) return content;

    final accent = ColorSeed.boldOrangeStrong.color;
    return Scaffold(
      appBar: AppBar(
        title: const Text('내가 찜한 글', style: TextStyle(fontSize: 16)),
        centerTitle: true,
        foregroundColor: accent,
        leading: BackButton(color: accent),
      ),
      body: content,
    );
  }
}

class _LikedConcerts extends StatelessWidget {
  const _LikedConcerts();

  @override
  Widget build(BuildContext context) {
    final sessionController = Get.find<SessionController>();
    return Obx(() {
      final posts = sessionController.likedConcertPosts;
      if (posts.isEmpty) {
        return const Center(
          child: Text(
            '아직 찜한 공연 글이 없어요',
            style: TextStyle(fontSize: 15, color: Colors.grey),
          ),
        );
      }

      return ListView.separated(
        key: const PageStorageKey('likedConcerts'),
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        itemCount: posts.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) => ConcertPostCard(
          post: posts[index],
          showType: true,
        ),
      );
    });
  }
}
