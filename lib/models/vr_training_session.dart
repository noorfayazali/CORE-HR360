import 'package:json_annotation/json_annotation.dart';

part 'vr_training_session.g.dart';

@JsonSerializable()
class VRTrainingSession {
  final String id;
  final String employeeId;
  final String scenarioType;
  final String title;
  final String description;
  final int durationMinutes;
  final String difficultyLevel;
  final String safetyRequirements;
  final String equipmentNeeded;
  final String status; // 'not_started', 'in_progress', 'completed', 'failed'
  final double score;
  final int completionTime;
  final DateTime? startedAt;
  final DateTime? completedAt;
  final Map<String, dynamic> performanceMetrics;
  final String feedback;

  VRTrainingSession({
    required this.id,
    required this.employeeId,
    required this.scenarioType,
    required this.title,
    required this.description,
    required this.durationMinutes,
    required this.difficultyLevel,
    required this.safetyRequirements,
    required this.equipmentNeeded,
    required this.status,
    required this.score,
    required this.completionTime,
    this.startedAt,
    this.completedAt,
    required this.performanceMetrics,
    required this.feedback,
  });

  factory VRTrainingSession.fromJson(Map<String, dynamic> json) =>
      _$VRTrainingSessionFromJson(json);

  Map<String, dynamic> toJson() => _$VRTrainingSessionToJson(this);

  bool get isCompleted => status == 'completed';
  bool get isInProgress => status == 'in_progress';
  bool get isPassed => score >= 70.0;

  Duration get duration => Duration(minutes: durationMinutes);
  Duration get actualDuration => Duration(seconds: completionTime);

  double get completionPercentage {
    if (durationMinutes == 0) return 0.0;
    return (completionTime / (durationMinutes * 60)).clamp(0.0, 1.0) * 100;
  }

  String get statusDisplay {
    switch (status) {
      case 'not_started':
        return 'Not Started';
      case 'in_progress':
        return 'In Progress';
      case 'completed':
        return isPassed ? 'Passed' : 'Failed';
      case 'failed':
        return 'Failed';
      default:
        return 'Unknown';
    }
  }

  VRTrainingSession copyWith({
    String? id,
    String? employeeId,
    String? scenarioType,
    String? title,
    String? description,
    int? durationMinutes,
    String? difficultyLevel,
    String? safetyRequirements,
    String? equipmentNeeded,
    String? status,
    double? score,
    int? completionTime,
    DateTime? startedAt,
    DateTime? completedAt,
    Map<String, dynamic>? performanceMetrics,
    String? feedback,
  }) {
    return VRTrainingSession(
      id: id ?? this.id,
      employeeId: employeeId ?? this.employeeId,
      scenarioType: scenarioType ?? this.scenarioType,
      title: title ?? this.title,
      description: description ?? this.description,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      difficultyLevel: difficultyLevel ?? this.difficultyLevel,
      safetyRequirements: safetyRequirements ?? this.safetyRequirements,
      equipmentNeeded: equipmentNeeded ?? this.equipmentNeeded,
      status: status ?? this.status,
      score: score ?? this.score,
      completionTime: completionTime ?? this.completionTime,
      startedAt: startedAt ?? this.startedAt,
      completedAt: completedAt ?? this.completedAt,
      performanceMetrics: performanceMetrics ?? this.performanceMetrics,
      feedback: feedback ?? this.feedback,
    );
  }
}

@JsonSerializable()
class VRScenario {
  final String id;
  final String title;
  final String category;
  final String description;
  final String difficultyLevel;
  final int estimatedDuration;
  final String learningObjectives;
  final String safetyWarnings;
  final String equipmentRequirements;
  final bool isActive;

  VRScenario({
    required this.id,
    required this.title,
    required this.category,
    required this.description,
    required this.difficultyLevel,
    required this.estimatedDuration,
    required this.learningObjectives,
    required this.safetyWarnings,
    required this.equipmentRequirements,
    required this.isActive,
  });

  factory VRScenario.fromJson(Map<String, dynamic> json) =>
      _$VRScenarioFromJson(json);

  Map<String, dynamic> toJson() => _$VRScenarioToJson(this);

  Duration get duration => Duration(minutes: estimatedDuration);

  bool get isBeginner => difficultyLevel == 'Beginner';
  bool get isIntermediate => difficultyLevel == 'Intermediate';
  bool get isAdvanced => difficultyLevel == 'Advanced';
}

@JsonSerializable()
class VRPerformanceData {
  final String id;
  final String sessionId;
  final String employeeId;
  final String metricType;
  final double metricValue;
  final DateTime timestamp;

  VRPerformanceData({
    required this.id,
    required this.sessionId,
    required this.employeeId,
    required this.metricType,
    required this.metricValue,
    required this.timestamp,
  });

  factory VRPerformanceData.fromJson(Map<String, dynamic> json) =>
      _$VRPerformanceDataFromJson(json);

  Map<String, dynamic> toJson() => _$VRPerformanceDataToJson(this);
}
