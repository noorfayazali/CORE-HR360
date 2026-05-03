// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'training.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

TrainingCourse _$TrainingCourseFromJson(Map<String, dynamic> json) =>
    TrainingCourse(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String,
      instructor: json['instructor'] as String,
      department: json['department'] as String,
      category: $enumDecode(_$TrainingCategoryEnumMap, json['category']),
      type: $enumDecode(_$TrainingTypeEnumMap, json['type']),
      startDate: DateTime.parse(json['startDate'] as String),
      endDate: DateTime.parse(json['endDate'] as String),
      durationHours: (json['durationHours'] as num).toInt(),
      cost: (json['cost'] as num).toDouble(),
      maxParticipants: (json['maxParticipants'] as num).toInt(),
      enrolledCount: (json['enrolledCount'] as num).toInt(),
      location: json['location'] as String,
      prerequisites: (json['prerequisites'] as List<dynamic>)
          .map((e) => e as String)
          .toList(),
      learningObjectives: (json['learningObjectives'] as List<dynamic>)
          .map((e) => e as String)
          .toList(),
      imageUrl: json['imageUrl'] as String?,
      isActive: json['isActive'] as bool,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );

Map<String, dynamic> _$TrainingCourseToJson(TrainingCourse instance) =>
    <String, dynamic>{
      'id': instance.id,
      'title': instance.title,
      'description': instance.description,
      'instructor': instance.instructor,
      'department': instance.department,
      'category': _$TrainingCategoryEnumMap[instance.category]!,
      'type': _$TrainingTypeEnumMap[instance.type]!,
      'startDate': instance.startDate.toIso8601String(),
      'endDate': instance.endDate.toIso8601String(),
      'durationHours': instance.durationHours,
      'cost': instance.cost,
      'maxParticipants': instance.maxParticipants,
      'enrolledCount': instance.enrolledCount,
      'location': instance.location,
      'prerequisites': instance.prerequisites,
      'learningObjectives': instance.learningObjectives,
      'imageUrl': instance.imageUrl,
      'isActive': instance.isActive,
      'createdAt': instance.createdAt.toIso8601String(),
      'updatedAt': instance.updatedAt.toIso8601String(),
    };

const _$TrainingCategoryEnumMap = {
  TrainingCategory.technical: 'technical',
  TrainingCategory.softSkills: 'softSkills',
  TrainingCategory.leadership: 'leadership',
  TrainingCategory.compliance: 'compliance',
  TrainingCategory.safety: 'safety',
  TrainingCategory.industrySpecific: 'industrySpecific',
  TrainingCategory.certification: 'certification',
};

const _$TrainingTypeEnumMap = {
  TrainingType.online: 'online',
  TrainingType.classroom: 'classroom',
  TrainingType.blended: 'blended',
  TrainingType.selfPaced: 'selfPaced',
};

TrainingEnrollment _$TrainingEnrollmentFromJson(Map<String, dynamic> json) =>
    TrainingEnrollment(
      id: json['id'] as String,
      employeeId: json['employeeId'] as String,
      courseId: json['courseId'] as String,
      status: $enumDecode(_$EnrollmentStatusEnumMap, json['status']),
      enrollmentDate: DateTime.parse(json['enrollmentDate'] as String),
      approvalDate: json['approvalDate'] == null
          ? null
          : DateTime.parse(json['approvalDate'] as String),
      completionDate: json['completionDate'] == null
          ? null
          : DateTime.parse(json['completionDate'] as String),
      progress: (json['progress'] as num).toDouble(),
      score: (json['score'] as num).toInt(),
      rating: (json['rating'] as num).toInt(),
      certificateUrl: json['certificateUrl'] as String?,
      feedback: json['feedback'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );

Map<String, dynamic> _$TrainingEnrollmentToJson(TrainingEnrollment instance) =>
    <String, dynamic>{
      'id': instance.id,
      'employeeId': instance.employeeId,
      'courseId': instance.courseId,
      'status': _$EnrollmentStatusEnumMap[instance.status]!,
      'enrollmentDate': instance.enrollmentDate.toIso8601String(),
      'approvalDate': instance.approvalDate?.toIso8601String(),
      'completionDate': instance.completionDate?.toIso8601String(),
      'progress': instance.progress,
      'score': instance.score,
      'rating': instance.rating,
      'certificateUrl': instance.certificateUrl,
      'feedback': instance.feedback,
      'createdAt': instance.createdAt.toIso8601String(),
      'updatedAt': instance.updatedAt.toIso8601String(),
    };

const _$EnrollmentStatusEnumMap = {
  EnrollmentStatus.pending: 'pending',
  EnrollmentStatus.approved: 'approved',
  EnrollmentStatus.rejected: 'rejected',
  EnrollmentStatus.completed: 'completed',
  EnrollmentStatus.cancelled: 'cancelled',
};

TrainingModule _$TrainingModuleFromJson(Map<String, dynamic> json) =>
    TrainingModule(
      id: json['id'] as String,
      courseId: json['courseId'] as String,
      title: json['title'] as String,
      description: json['description'] as String,
      contentType: json['contentType'] as String,
      contentUrl: json['contentUrl'] as String,
      order: (json['order'] as num).toInt(),
      durationMinutes: (json['durationMinutes'] as num).toInt(),
      isRequired: json['isRequired'] as bool,
      resources:
          (json['resources'] as List<dynamic>).map((e) => e as String).toList(),
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );

Map<String, dynamic> _$TrainingModuleToJson(TrainingModule instance) =>
    <String, dynamic>{
      'id': instance.id,
      'courseId': instance.courseId,
      'title': instance.title,
      'description': instance.description,
      'contentType': instance.contentType,
      'contentUrl': instance.contentUrl,
      'order': instance.order,
      'durationMinutes': instance.durationMinutes,
      'isRequired': instance.isRequired,
      'resources': instance.resources,
      'createdAt': instance.createdAt.toIso8601String(),
      'updatedAt': instance.updatedAt.toIso8601String(),
    };

TrainingProgress _$TrainingProgressFromJson(Map<String, dynamic> json) =>
    TrainingProgress(
      id: json['id'] as String,
      enrollmentId: json['enrollmentId'] as String,
      moduleId: json['moduleId'] as String,
      isCompleted: json['isCompleted'] as bool,
      timeSpentMinutes: (json['timeSpentMinutes'] as num).toInt(),
      completedAt: json['completedAt'] == null
          ? null
          : DateTime.parse(json['completedAt'] as String),
      score: (json['score'] as num).toInt(),
      lastAccessedAt: DateTime.parse(json['lastAccessedAt'] as String),
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );

Map<String, dynamic> _$TrainingProgressToJson(TrainingProgress instance) =>
    <String, dynamic>{
      'id': instance.id,
      'enrollmentId': instance.enrollmentId,
      'moduleId': instance.moduleId,
      'isCompleted': instance.isCompleted,
      'timeSpentMinutes': instance.timeSpentMinutes,
      'completedAt': instance.completedAt?.toIso8601String(),
      'score': instance.score,
      'lastAccessedAt': instance.lastAccessedAt.toIso8601String(),
      'createdAt': instance.createdAt.toIso8601String(),
      'updatedAt': instance.updatedAt.toIso8601String(),
    };
