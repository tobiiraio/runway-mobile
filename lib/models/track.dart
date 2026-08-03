import 'phase.dart';

class RateEntry {
  final String effectiveFrom;
  final double hoursPerWeekday;

  const RateEntry({required this.effectiveFrom, required this.hoursPerWeekday});

  factory RateEntry.fromJson(Map<String, dynamic> j) => RateEntry(
    effectiveFrom: j['effectiveFrom'] as String,
    hoursPerWeekday: (j['hoursPerWeekday'] as num).toDouble(),
  );

  Map<String, dynamic> toJson() => {
    'effectiveFrom': effectiveFrom,
    'hoursPerWeekday': hoursPerWeekday,
  };
}

class Track {
  final String id;
  final String userId;
  final String title;
  final String? color;
  final double targetHours;
  final String startDate;
  final String endDate;
  final List<RateEntry> rateSchedule;
  final String? slotStart; // HH:mm — fallback
  final String? slotEnd;
  final List<TrackPhaseOverride> phases;
  final bool active;
  final DateTime createdAt;

  const Track({
    required this.id,
    required this.userId,
    required this.title,
    this.color,
    required this.targetHours,
    required this.startDate,
    required this.endDate,
    required this.rateSchedule,
    this.slotStart,
    this.slotEnd,
    this.phases = const [],
    required this.active,
    required this.createdAt,
  });

  factory Track.fromJson(Map<String, dynamic> j) => Track(
    id: j['_id'] as String,
    userId: j['userId'] as String,
    title: j['title'] as String,
    color: j['color'] as String?,
    targetHours: (j['targetHours'] as num).toDouble(),
    startDate: j['startDate'] as String,
    endDate: j['endDate'] as String,
    rateSchedule: (j['rateSchedule'] as List)
        .map((e) => RateEntry.fromJson(e as Map<String, dynamic>))
        .toList(),
    slotStart: j['slotStart'] as String?,
    slotEnd: j['slotEnd'] as String?,
    phases: j['phases'] != null
        ? (j['phases'] as List)
            .map((e) => TrackPhaseOverride.fromJson(e as Map<String, dynamic>))
            .toList()
        : [],
    active: j['active'] as bool,
    createdAt: DateTime.parse(j['createdAt'] as String),
  );

  Track copyWith({
    bool? active,
    String? title,
    String? color,
    double? targetHours,
    String? endDate,
    List<RateEntry>? rateSchedule,
    String? slotStart,
    String? slotEnd,
    List<TrackPhaseOverride>? phases,
  }) => Track(
    id: id,
    userId: userId,
    title: title ?? this.title,
    color: color ?? this.color,
    targetHours: targetHours ?? this.targetHours,
    startDate: startDate,
    endDate: endDate ?? this.endDate,
    rateSchedule: rateSchedule ?? this.rateSchedule,
    slotStart: slotStart ?? this.slotStart,
    slotEnd: slotEnd ?? this.slotEnd,
    phases: phases ?? this.phases,
    active: active ?? this.active,
    createdAt: createdAt,
  );
}
