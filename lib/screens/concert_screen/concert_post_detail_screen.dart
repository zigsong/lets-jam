import 'package:flutter/material.dart';
import 'package:lets_jam/models/concert_post.dart';

class ConcertPostDetailScreen extends StatelessWidget {
  const ConcertPostDetailScreen({super.key, required this.post});

  final ConcertPost post;

  @override
  Widget build(BuildContext context) {
    final date = post.date;
    final role = post.role;

    return Scaffold(
      appBar: AppBar(title: Text(post.type.label)),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          children: [
            if (post.isExample) const Text('예시'),
            Text(post.title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            if (post.posterAsset case final posterAsset?) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.asset(posterAsset, fit: BoxFit.fitWidth),
              ),
              const SizedBox(height: 12),
            ],
            if (date != null) Text('공연 날짜 · ${formatConcertDate(date)}'),
            Text('공연 장소 · ${post.location}'),
            if (role != null) Text('모집 세션 · $role'),
            Text('연락처 · ${post.contact}'),
            const SizedBox(height: 16),
            Text(post.description),
          ],
        ),
      ),
    );
  }
}
