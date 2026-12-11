enum ConcertPostType {
  promotion('우리 공연 홍보', '등록된 공연 홍보가 없어요'),
  recruitment('공연 밴드 모집', '등록된 공연 밴드 모집이 없어요');

  const ConcertPostType(this.label, this.emptyMessage);

  final String label;
  final String emptyMessage;
}

class ConcertPost {
  const ConcertPost({
    required this.type,
    required this.title,
    required this.description,
    required this.location,
    required this.contact,
    this.date,
    this.role,
    this.posterAsset,
    this.isExample = false,
  });

  final ConcertPostType type;
  final String title;
  final String description;
  final String location;
  final String contact;
  final DateTime? date;
  final String? role;
  final String? posterAsset;
  final bool isExample;
}

String formatConcertDate(DateTime date) {
  final day = '${date.year}년 ${date.month}월 ${date.day}일';
  if (date.hour == 0 && date.minute == 0) return day;
  final minute = date.minute.toString().padLeft(2, '0');
  return '$day ${date.hour}:$minute';
}
