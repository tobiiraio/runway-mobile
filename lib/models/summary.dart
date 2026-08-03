class TodaySession {
  final int minutes;
  final DateTime time;

  const TodaySession({required this.minutes, required this.time});

  factory TodaySession.fromJson(Map<String, dynamic> j) => TodaySession(
    minutes: j['minutes'] as int,
    time: DateTime.parse(j['time'] as String).toLocal(),
  );
}

class LatestMilestone {
  final String date;
  final String note;
  final int? energyRating;

  const LatestMilestone({required this.date, required this.note, this.energyRating});

  factory LatestMilestone.fromJson(Map<String, dynamic> j) => LatestMilestone(
    date: j['date'] as String,
    note: j['note'] as String,
    energyRating: j['energyRating'] as int?,
  );
}

class TrackSummary {
  final String trackId;
  final String title;
  final double target;
  final double loggedHours;
  final double expectedHours;
  final String status;
  final LatestMilestone? latestMilestone;
  final String? lastSessionDate;
  final DateTime? lastSessionTime;
  final List<TodaySession> todaySessions;
  final List<String> sessionDates; // YYYY-MM-DD, last 35 days
  final String? slotStart; // HH:mm
  final String? slotEnd;   // HH:mm

  const TrackSummary({
    required this.trackId,
    required this.title,
    required this.target,
    required this.loggedHours,
    required this.expectedHours,
    required this.status,
    this.latestMilestone,
    this.lastSessionDate,
    this.lastSessionTime,
    this.todaySessions = const [],
    this.sessionDates = const [],
    this.slotStart,
    this.slotEnd,
  });

  factory TrackSummary.fromJson(Map<String, dynamic> j) => TrackSummary(
    trackId: j['trackId'] as String,
    title: j['title'] as String,
    target: (j['target'] as num).toDouble(),
    loggedHours: (j['loggedHours'] as num).toDouble(),
    expectedHours: (j['expectedHours'] as num).toDouble(),
    status: j['status'] as String,
    latestMilestone: j['latestMilestone'] != null
        ? LatestMilestone.fromJson(j['latestMilestone'] as Map<String, dynamic>)
        : null,
    lastSessionDate: j['lastSessionDate'] as String?,
    lastSessionTime: j['lastSessionTime'] != null
        ? DateTime.parse(j['lastSessionTime'] as String).toLocal()
        : null,
    todaySessions: (j['todaySessions'] as List? ?? [])
        .map((e) => TodaySession.fromJson(e as Map<String, dynamic>))
        .toList(),
    sessionDates: (j['sessionDates'] as List? ?? []).cast<String>(),
    slotStart: j['slotStart'] as String?,
    slotEnd: j['slotEnd'] as String?,
  );

  TrackSummary copyWith({double? loggedHours}) => TrackSummary(
    trackId: trackId,
    title: title,
    target: target,
    loggedHours: loggedHours ?? this.loggedHours,
    expectedHours: expectedHours,
    status: status,
    latestMilestone: latestMilestone,
    lastSessionDate: lastSessionDate,
    lastSessionTime: lastSessionTime,
    todaySessions: todaySessions,
    sessionDates: sessionDates,
    slotStart: slotStart,
    slotEnd: slotEnd,
  );
}
