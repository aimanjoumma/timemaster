class ActivityProgress {
  int? id;
  int activityId;
  DateTime date;
  int startTs;
  int endTs;
  int plannedMinutes;
  int actualMinutes;
  int extraMinutes;
  String paramValuesJson;
  String notes;

  ActivityProgress({
    this.id,
    required this.activityId,
    required this.date,
    required this.startTs,
    required this.endTs,
    required this.plannedMinutes,
    required this.actualMinutes,
    required this.extraMinutes,
    this.paramValuesJson = '{}',
    this.notes = '',
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'activity_id': activityId,
      'date': date.toIso8601String(),
      'start_ts': startTs,
      'end_ts': endTs,
      'planned_minutes': plannedMinutes,
      'actual_minutes': actualMinutes,
      'extra_minutes': extraMinutes,
      'param_values_json': paramValuesJson,
      'notes': notes,
    };
  }

  factory ActivityProgress.fromMap(Map<String, dynamic> m) {
    return ActivityProgress(
      id: m['id'] as int?,
      activityId: m['activity_id'] as int,
      date: DateTime.parse(m['date'] as String),
      startTs: m['start_ts'] as int,
      endTs: m['end_ts'] as int,
      plannedMinutes: m['planned_minutes'] as int,
      actualMinutes: m['actual_minutes'] as int,
      extraMinutes: m['extra_minutes'] as int,
      paramValuesJson: (m['param_values_json'] as String?) ?? '{}',
      notes: (m['notes'] as String?) ?? '',
    );
  }
}
