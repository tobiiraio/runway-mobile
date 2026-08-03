class Milestone {
  final String id;
  final String userId;
  final String trackId;
  final String date;
  final String note;
  final int? energyRating;
  final DateTime createdAt;

  const Milestone({
    required this.id,
    required this.userId,
    required this.trackId,
    required this.date,
    required this.note,
    this.energyRating,
    required this.createdAt,
  });

  factory Milestone.fromJson(Map<String, dynamic> j) => Milestone(
    id: j['_id'] as String,
    userId: j['userId'] as String,
    trackId: j['trackId'] as String,
    date: j['date'] as String,
    note: j['note'] as String,
    energyRating: j['energyRating'] as int?,
    createdAt: DateTime.parse(j['createdAt'] as String),
  );
}
