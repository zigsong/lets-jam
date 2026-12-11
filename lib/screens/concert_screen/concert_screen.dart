import 'package:flutter/material.dart';
import 'package:lets_jam/models/concert_post.dart';
import 'package:lets_jam/screens/concert_screen/concert_post_card.dart';
import 'package:lets_jam/utils/color_seed_enum.dart';
import 'package:lets_jam/widgets/main_tab_header.dart';

export 'package:lets_jam/models/concert_post.dart';

class ConcertScreen extends StatefulWidget {
  const ConcertScreen({
    super.key,
    required this.posts,
    this.initialType = ConcertPostType.promotion,
  });

  final List<ConcertPost> posts;
  final ConcertPostType initialType;

  @override
  State<ConcertScreen> createState() => _ConcertScreenState();
}

class _ConcertScreenState extends State<ConcertScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: ConcertPostType.values.length,
      initialIndex: widget.initialType.index,
      vsync: this,
    );
  }

  @override
  void didUpdateWidget(covariant ConcertScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialType != oldWidget.initialType ||
        widget.posts.length > oldWidget.posts.length) {
      _tabController.index = widget.initialType.index;
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          const MainTabHeader(title: '공연'),
          TabBar(
            controller: _tabController,
            labelColor: ColorSeed.boldOrangeStrong.color,
            unselectedLabelColor: ColorSeed.meticulousGrayMedium.color,
            indicatorColor: ColorSeed.boldOrangeStrong.color,
            indicatorSize: TabBarIndicatorSize.tab,
            tabs: [
              for (final type in ConcertPostType.values) Tab(text: type.label),
            ],
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                for (final type in ConcertPostType.values)
                  _ConcertPostList(
                    type: type,
                    posts: widget.posts
                        .where((post) => post.type == type)
                        .toList(),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ConcertPostList extends StatelessWidget {
  const _ConcertPostList({required this.type, required this.posts});

  final ConcertPostType type;
  final List<ConcertPost> posts;

  @override
  Widget build(BuildContext context) {
    if (posts.isEmpty) {
      return Center(
        child: Text(
          type.emptyMessage,
          style: TextStyle(color: ColorSeed.meticulousGrayMedium.color),
        ),
      );
    }

    return ListView.separated(
      key: PageStorageKey(type),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
      itemCount: posts.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) => ConcertPostCard(post: posts[index]),
    );
  }
}
