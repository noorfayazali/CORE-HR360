


class WorkShift {
  final String id;
  final String name; // 'General', 'Morning', 'Night'
  final String startTime; // "09:00"
  final String endTime; // "18:00"
  final int breakDurationMinutes;
  final bool isNightShift;
  final DateTime createdAt;

  WorkShift({
    required this.id,
    required this.name,
    required this.startTime,
    required this.endTime,
    required this.breakDurationMinutes,
    required this.isNightShift,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'startTime': startTime,
    'endTime': endTime,
    'breakDurationMinutes': breakDurationMinutes,
    'isNightShift': isNightShift ? 1 : 0,
    'createdAt': createdAt.toIso8601String(),
  };

  factory WorkShift.fromJson(Map<String, dynamic> json) => WorkShift(
    id: json['id'],
    name: json['name'],
    startTime: json['startTime'],
    endTime: json['endTime'],
    breakDurationMinutes: json['breakDurationMinutes'],
    isNightShift: json['isNightShift'] == 1,
    createdAt: DateTime.parse(json['createdAt']),
  );
}
