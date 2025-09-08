import 'dart:convert';

class Activity {
  int? id;
  String name;
  int plannedMinutes;
  List<int> weekdays; // List of days (0=Mon .. 6=Sun)
  String parametersJson; // JSON list of parameter definitions (e.g. [{"name":"chapter","type":"int"}])
  bool isCompleted;
  Map<String, dynamic> currentValues; // Stores current values for parameters

  int orderIndex;

  Activity({
    this.id,
    required this.name,
    required this.plannedMinutes,
    required List<int>? weekdays,
    this.parametersJson = '[]',
    this.isCompleted = false,
    Map<String, dynamic>? currentValues,
    this.orderIndex = 0,
  }) : 
    this.weekdays = weekdays ?? [0],
    this.currentValues = currentValues ?? {};

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'planned_minutes': plannedMinutes,
      'weekdays_json': json.encode(weekdays),
      'parameters_json': parametersJson,
      'is_completed': isCompleted ? 1 : 0,
      'current_values_json': json.encode(currentValues),
      'order_index': orderIndex,
    };
  }

  factory Activity.fromMap(Map<String, dynamic> m) {
    return Activity(
      id: m['id'] as int?,
      name: m['name'] as String,
      plannedMinutes: m['planned_minutes'] as int,
      weekdays: (json.decode(m['weekdays_json'] as String) as List).cast<int>(),
      parametersJson: (m['parameters_json'] as String?) ?? '[]',
      isCompleted: (m['is_completed'] as int?) == 1,
      currentValues: json.decode(m['current_values_json'] as String? ?? '{}') as Map<String, dynamic>,
      orderIndex: m['order_index'] as int? ?? 0,
    );
  }

  List<dynamic> get parameters => json.decode(parametersJson);
}
