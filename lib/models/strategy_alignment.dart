
import 'package:uuid/uuid.dart';

class StrategySurvey {
  final String id;
  final String employeeId;
  final String quarter; // "Q1-2026"
  final int strategyScore; // 1-10
  final int structureScore;
  final int systemsScore;
  final int styleScore;
  final int staffScore;
  final int skillsScore;
  final int sharedValuesScore;
  final String? feedback;
  final DateTime submittedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  StrategySurvey({
    required this.id,
    required this.employeeId,
    required this.quarter,
    required this.strategyScore,
    required this.structureScore,
    required this.systemsScore,
    required this.styleScore,
    required this.staffScore,
    required this.skillsScore,
    required this.sharedValuesScore,
    this.feedback,
    required this.submittedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  factory StrategySurvey.create({
    required String employeeId,
    required String quarter,
    required int strategyScore,
    required int structureScore,
    required int systemsScore,
    required int styleScore,
    required int staffScore,
    required int skillsScore,
    required int sharedValuesScore,
    String? feedback,
  }) {
    final now = DateTime.now();
    return StrategySurvey(
      id: const Uuid().v4(),
      employeeId: employeeId,
      quarter: quarter,
      strategyScore: strategyScore,
      structureScore: structureScore,
      systemsScore: systemsScore,
      styleScore: styleScore,
      staffScore: staffScore,
      skillsScore: skillsScore,
      sharedValuesScore: sharedValuesScore,
      feedback: feedback,
      submittedAt: now,
      createdAt: now,
      updatedAt: now,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'employeeId': employeeId,
      'quarter': quarter,
      'strategyScore': strategyScore,
      'structureScore': structureScore,
      'systemsScore': systemsScore,
      'styleScore': styleScore,
      'staffScore': staffScore,
      'skillsScore': skillsScore,
      'sharedValuesScore': sharedValuesScore,
      'feedback': feedback,
      'submittedAt': submittedAt.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory StrategySurvey.fromJson(Map<String, dynamic> json) {
    return StrategySurvey(
      id: json['id'],
      employeeId: json['employeeId'],
      quarter: json['quarter'],
      strategyScore: json['strategyScore'],
      structureScore: json['structureScore'],
      systemsScore: json['systemsScore'],
      styleScore: json['styleScore'],
      staffScore: json['staffScore'],
      skillsScore: json['skillsScore'],
      sharedValuesScore: json['sharedValuesScore'],
      feedback: json['feedback'],
      submittedAt: DateTime.parse(json['submittedAt']),
      createdAt: DateTime.parse(json['createdAt']),
      updatedAt: DateTime.parse(json['updatedAt']),
    );
  }
}
