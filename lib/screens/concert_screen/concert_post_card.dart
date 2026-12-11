import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lets_jam/controllers/session_controller.dart';
import 'package:lets_jam/models/concert_post.dart';
import 'package:lets_jam/screens/concert_screen/concert_post_detail_screen.dart';
import 'package:lets_jam/utils/color_seed_enum.dart';
import 'package:lets_jam/utils/navigation.dart';

class ConcertPostCard extends StatelessWidget {
  const ConcertPostCard({super.key, required this.post, this.showType = false});

  final ConcertPost post;
  final bool showType;

  @override
  Widget build(BuildContext context) {
    final sessionController = Get.find<SessionController>();
    final date = post.date;
    final role = post.role;
    final posterAsset = post.posterAsset;
    final isPromotion = post.type == ConcertPostType.promotion;
    final accent = ColorSeed.boldOrangeStrong.color;
    final labels = [
      if (showType) isPromotion ? '홍보' : '모집',
      if (post.isExample) '예시',
    ];
    final highlight = !isPromotion && role != null
        ? '모집 세션 · $role'
        : date == null
            ? null
            : formatConcertDate(date);

    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: ColorSeed.meticulousGrayLight.color),
        borderRadius: BorderRadius.circular(12),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => pushScreen<void>(
          context,
          ConcertPostDetailScreen(post: post),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (posterAsset != null)
              AspectRatio(
                aspectRatio: 2,
                child: Image.asset(
                  posterAsset,
                  fit: BoxFit.cover,
                  excludeFromSemantics: true,
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (labels.isNotEmpty)
                              Text(
                                labels.join(' · '),
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: accent,
                                ),
                              ),
                            Text(
                              post.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Obx(() {
                        final isLiked =
                            sessionController.likedConcertPosts.contains(post);
                        return IconButton(
                          tooltip: isLiked ? '찜 취소' : '찜하기',
                          isSelected: isLiked,
                          icon: const Icon(Icons.favorite_border),
                          selectedIcon: Icon(Icons.favorite, color: accent),
                          onPressed: () =>
                              sessionController.toggleConcertLike(post),
                        );
                      }),
                    ],
                  ),
                  if (highlight != null) ...[
                    const SizedBox(height: 4),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: ColorSeed.boldOrangeLight.color,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        child: Text(
                          highlight,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: ColorSeed.organizedBlackMedium.color,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        Icons.place_outlined,
                        size: 17,
                        color: ColorSeed.organizedBlackLight.color,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          post.location,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: ColorSeed.organizedBlackLight.color,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    post.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style:
                        TextStyle(color: ColorSeed.organizedBlackLight.color),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
