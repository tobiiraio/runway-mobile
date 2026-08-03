class Phase {
  final String id;
  final String name;
  final String startDate; // YYYY-MM-DD
  final String endDate;   // YYYY-MM-DD

  const Phase({
    required this.id,
    required this.name,
    required this.startDate,
    required this.endDate,
  });

  factory Phase.fromJson(Map<String, dynamic> j) => Phase(
    id: j['_id'] as String,
    name: j['name'] as String,
    startDate: j['startDate'] as String,
    endDate: j['endDate'] as String,
  );

  Phase copyWith({String? name, String? startDate, String? endDate}) => Phase(
    id: id,
    name: name ?? this.name,
    startDate: startDate ?? this.startDate,
    endDate: endDate ?? this.endDate,
  );

  bool get isActive {
    final today = DateTime.now().toIso8601String().substring(0, 10);
    return startDate.compareTo(today) <= 0 && endDate.compareTo(today) >= 0;
  }
}

class TrackPhaseOverride {
  final String phaseId;
  final double? targetHours;
  final String? slotStart;
  final String? slotEnd;

  const TrackPhaseOverride({
    required this.phaseId,
    this.targetHours,
    this.slotStart,
    this.slotEnd,
  });

  factory TrackPhaseOverride.fromJson(Map<String, dynamic> j) => TrackPhaseOverride(
    phaseId: j['phaseId'] as String,
    targetHours: j['targetHours'] != null ? (j['targetHours'] as num).toDouble() : null,
    slotStart: j['slotStart'] as String?,
    slotEnd: j['slotEnd'] as String?,
  );

  Map<String, dynamic> toJson() => {
    'phaseId': phaseId,
    if (targetHours != null) 'targetHours': targetHours,
    if (slotStart != null) 'slotStart': slotStart,
    if (slotEnd != null) 'slotEnd': slotEnd,
  };
}
