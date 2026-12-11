import 'package:flutter/material.dart';
import 'package:lets_jam/models/post_model.dart';
import 'package:lets_jam/screens/post_detail_screen/post_detail_screen.dart';
import 'package:lets_jam/utils/color_seed_enum.dart';
import 'package:lets_jam/utils/custom_snackbar.dart';
import 'package:lets_jam/utils/navigation.dart';
import 'package:lets_jam/widgets/post_thumbnail.dart';

class ProfilePostsScreen extends StatefulWidget {
  const ProfilePostsScreen({
    super.key,
    required this.initialPosts,
    required this.loadPosts,
  });

  final List<PostModel> initialPosts;
  final Future<List<PostModel>> Function() loadPosts;

  @override
  State<ProfilePostsScreen> createState() => _ProfilePostsScreenState();
}

class _ProfilePostsScreenState extends State<ProfilePostsScreen> {
  late var _posts = widget.initialPosts;
  var _isLoading = true;
  var _requestId = 0;

  @override
  void initState() {
    super.initState();
    _refreshPosts();
  }

  Future<void> _openPost(PostModel post) async {
    await pushScreen<void>(
      context,
      PostDetailScreen(postId: post.id, userId: post.userId),
    );
    if (!mounted) return;
    await _refreshPosts();
  }

  Future<void> _refreshPosts() async {
    final requestId = ++_requestId;
    try {
      final posts = await widget.loadPosts();
      if (mounted && requestId == _requestId) {
        setState(() => _posts = posts);
      }
    } catch (error) {
      debugPrint('작성한 글 조회 에러: $error');
      if (!mounted || requestId != _requestId) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(customSnackbar('작성한 글을 불러오지 못했어요'));
    } finally {
      if (mounted && requestId == _requestId && _isLoading) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = ColorSeed.boldOrangeStrong.color;

    return Scaffold(
      appBar: AppBar(
        title: const Text('작성한 글', style: TextStyle(fontSize: 16)),
        foregroundColor: accent,
        leading: BackButton(color: accent),
      ),
      body: SafeArea(
        top: false,
        child: _posts.isEmpty
            ? Center(
                child: _isLoading
                    ? const CircularProgressIndicator()
                    : const Text('아직 작성한 글이 없어요'),
              )
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                itemCount: _posts.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final post = _posts[index];

                  return GestureDetector(
                    key: ValueKey(post.id),
                    onTap: () => _openPost(post),
                    child: PostThumbnail(
                      post: post,
                      withPrefixTag: true,
                    ),
                  );
                },
              ),
      ),
    );
  }
}
