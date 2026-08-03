class Session {
  final String id;
  final String userId;
  final String trackId;
  final int minutes;
  final String date;
  final String? notes;
  final DateTime createdAt;

  const Session({
    required this.id,
    required this.userId,
    required this.trackId,
    required this.minutes,
    required this.date,
    this.notes,
    required this.createdAt,
  });

  factory Session.fromJson(Map<String, dynamic> j) => Session(
    id: j['_id'] as String,
    userId: j['userId'] as String,
    trackId: j['trackId'] as String,
    minutes: j['minutes'] as int,
    date: j['date'] as String,
    notes: j['notes'] as String?,
    createdAt: DateTime.parse(j['createdAt'] as String),
  );
}
