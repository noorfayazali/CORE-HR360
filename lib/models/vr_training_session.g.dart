// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'vr_training_session.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

VRTrainingSession _$VRTrainingSessionFromJson(Map<String, dynamic> json) =>
    VRTrainingSession(
      id: json['id'] as String,
      employeeId: json['employeeId'] as String,
      scenarioType: json['scenarioType'] as String,
      title: json['title'] as String,
      description: json['description'] as String,
      durationMinutes: (json['durationMinutes'] as num).toInt(),
      difficultyLevel: json['difficultyLevel'] as String,
      safetyRequirements: json['safetyRequirements'] as String,
      equipmentNeeded: json['equipmentNeeded'] as String,
      status: json['status'] as String,
      score: (json['score'] as num).toDouble(),
      completionTime: (json['completionTime'] as num).toInt(),
      startedAt: json['startedAt'] == null
          ? null
          : DateTime.parse(json['startedAt'] as String),
      completedAt: json['completedAt'] == null
          ? null
          : DateTime.parse(json['completedAt'] as String),
      performanceMetrics: json['performanceMetrics'] as Map<String, dynamic>,
      feedback: json['feedback'] as String,
    );

Map<String, dynamic> _$VRTrainingSessionToJson(VRTrainingSession instance) =>
    <String, dynamic>{
      'id': instance.id,
      'employeeId': instance.employeeId,
      'scenarioType': instance.scenarioType,
      'title': instance.title,
      'description': instance.description,
      'durationMinutes': instance.durationMinutes,
      'difficultyLevel': instance.difficultyLevel,
      'safetyRequirements': instance.safetyRequirements,
      'equipmentNeeded': instance.equipmentNeeded,
      'status': instance.status,
      'score': instance.score,
      'completionTime': instance.completionTime,
      'startedAt': instance.startedAt?.toIso8601String(),
      'completedAt': instance.completedAt?.toIso8601String(),
      'performanceMetrics': instance.performanceMetrics,
      'feedback': instance.feedback,
    };

VRScenario _$VRScenarioFromJson(Map<String, dynamic> json) => VRScenario(
      id: json['id'] as String,
      title: json['title'] as String,
      category: json['category'] as String,
      description: json['description'] as String,
      difficultyLevel: json['difficultyLevel'] as String,
      estimatedDuration: (json['estimatedDuration'] as num).toInt(),
      learningObjectives: json['learningObjectives'] as String,
      safetyWarnings: json['safetyWarnings'] as String,
      equipmentRequirements: json['equipmentRequirements'] as String,
      isActive: json['isActive'] as bool,
    );

Map<String, dynamic> _$VRScenarioToJson(VRScenario instance) =>
    <String, dynamic>{
      'id': instance.id,
      'title': instance.title,
      'category': instance.category,
      'description': instance.description,
      'difficultyLevel': instance.difficultyLevel,
      'estimatedDuration': instance.estimatedDuration,
      'learningObjectives': instance.learningObjectives,
      'safetyWarnings': instance.safetyWarnings,
      'equipmentRequirements': instance.equipmentRequirements,
      'isActive': instance.isActive,
    };

VRPerformanceData _$VRPerformanceDataFromJson(Map<String, dynamic> json) =>
    VRPerformanceData(
      id: json['id'] as String,
      sessionId: json['sessionId'] as String,
      employeeId: json['employeeId'] as String,
      metricType: json['metricType'] as String,
      metricValue: (json['metricValue'] as num).toDouble(),
      timestamp: DateTime.parse(json['timestamp'] as String),
    );

Map<String, dynamic> _$VRPerformanceDataToJson(VRPerformanceData instance) =>
    <String, dynamic>{
      'id': instance.id,
      'sessionId': instance.sessionId,
      'employeeId': instance.employeeId,
      'metricType': instance.metricType,
      'metricValue': instance.metricValue,
      'timestamp': instance.timestamp.toIso8601String(),
    };
