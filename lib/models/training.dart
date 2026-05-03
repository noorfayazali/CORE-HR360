import 'package:json_annotation/json_annotation.dart';

part 'training.g.dart';

enum TrainingType { online, classroom, blended, selfPaced }

enum EnrollmentStatus { pending, approved, rejected, completed, cancelled }

enum TrainingCategory {
  technical,
  softSkills,
  leadership,
  compliance,
  safety,
  industrySpecific,
  certification
}

@JsonSerializable()
class TrainingCourse {
  final String id;
  final String title;
  final String description;
  final String instructor;
  final String department;
  final TrainingCategory category;
  final TrainingType type;
  final DateTime startDate;
  final DateTime endDate;
  final int durationHours;
  final double cost;
  final int maxParticipants;
  final int enrolledCount;
  final String location;
  final List<String> prerequisites;
  final List<String> learningObjectives;
  final String? imageUrl;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  TrainingCourse({
    required this.id,
    required this.title,
    required this.description,
    required this.instructor,
    required this.department,
    required this.category,
    required this.type,
    required this.startDate,
    required this.endDate,
    required this.durationHours,
    required this.cost,
    required this.maxParticipants,
    required this.enrolledCount,
    required this.location,
    required this.prerequisites,
    required this.learningObjectives,
    this.imageUrl,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isFull => enrolledCount >= maxParticipants;
  bool get isUpcoming => startDate.isAfter(DateTime.now());
  bool get isOngoing => startDate.isBefore(DateTime.now()) && endDate.isAfter(DateTime.now());
  bool get isCompleted => endDate.isBefore(DateTime.now());

  factory TrainingCourse.fromJson(Map<String, dynamic> json) => _$TrainingCourseFromJson(json);
  Map<String, dynamic> toJson() => _$TrainingCourseToJson(this);

  TrainingCourse copyWith({
    String? id,
    String? title,
    String? description,
    String? instructor,
    String? department,
    TrainingCategory? category,
    TrainingType? type,
    DateTime? startDate,
    DateTime? endDate,
    int? durationHours,
    double? cost,
    int? maxParticipants,
    int? enrolledCount,
    String? location,
    List<String>? prerequisites,
    List<String>? learningObjectives,
    String? imageUrl,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return TrainingCourse(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      instructor: instructor ?? this.instructor,
      department: department ?? this.department,
      category: category ?? this.category,
      type: type ?? this.type,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      durationHours: durationHours ?? this.durationHours,
      cost: cost ?? this.cost,
      maxParticipants: maxParticipants ?? this.maxParticipants,
      enrolledCount: enrolledCount ?? this.enrolledCount,
      location: location ?? this.location,
      prerequisites: prerequisites ?? this.prerequisites,
      learningObjectives: learningObjectives ?? this.learningObjectives,
      imageUrl: imageUrl ?? this.imageUrl,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

@JsonSerializable()
class TrainingEnrollment {
  final String id;
  final String employeeId;
  final String courseId;
  final EnrollmentStatus status;
  final DateTime enrollmentDate;
  final DateTime? approvalDate;
  final DateTime? completionDate;
  final double progress; // 0.0 to 100.0
  final int score; // 0 to 100
  final int rating; // 1 to 5 stars
  final String? certificateUrl;
  final String? feedback;
  final DateTime createdAt;
  final DateTime updatedAt;

  TrainingEnrollment({
    required this.id,
    required this.employeeId,
    required this.courseId,
    required this.status,
    required this.enrollmentDate,
    this.approvalDate,
    this.completionDate,
    required this.progress,
    required this.score,
    required this.rating,
    this.certificateUrl,
    this.feedback,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isCompleted => progress >= 100.0;
  bool get isApproved => status == EnrollmentStatus.approved;
  bool get isPending => status == EnrollmentStatus.pending;

  factory TrainingEnrollment.fromJson(Map<String, dynamic> json) => _$TrainingEnrollmentFromJson(json);
  Map<String, dynamic> toJson() => _$TrainingEnrollmentToJson(this);

  TrainingEnrollment copyWith({
    String? id,
    String? employeeId,
    String? courseId,
    EnrollmentStatus? status,
    DateTime? enrollmentDate,
    DateTime? approvalDate,
    DateTime? completionDate,
    double? progress,
    int? score,
    int? rating,
    String? certificateUrl,
    String? feedback,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return TrainingEnrollment(
      id: id ?? this.id,
      employeeId: employeeId ?? this.employeeId,
      courseId: courseId ?? this.courseId,
      status: status ?? this.status,
      enrollmentDate: enrollmentDate ?? this.enrollmentDate,
      approvalDate: approvalDate ?? this.approvalDate,
      completionDate: completionDate ?? this.completionDate,
      progress: progress ?? this.progress,
      score: score ?? this.score,
      rating: rating ?? this.rating,
      certificateUrl: certificateUrl ?? this.certificateUrl,
      feedback: feedback ?? this.feedback,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

@JsonSerializable()
class TrainingModule {
  final String id;
  final String courseId;
  final String title;
  final String description;
  final String contentType; // video, document, quiz, assignment
  final String contentUrl;
  final int order;
  final int durationMinutes;
  final bool isRequired;
  final List<String> resources;
  final DateTime createdAt;
  final DateTime updatedAt;

  TrainingModule({
    required this.id,
    required this.courseId,
    required this.title,
    required this.description,
    required this.contentType,
    required this.contentUrl,
    required this.order,
    required this.durationMinutes,
    required this.isRequired,
    required this.resources,
    required this.createdAt,
    required this.updatedAt,
  });

  factory TrainingModule.fromJson(Map<String, dynamic> json) => _$TrainingModuleFromJson(json);
  Map<String, dynamic> toJson() => _$TrainingModuleToJson(this);
}

@JsonSerializable()
class TrainingProgress {
  final String id;
  final String enrollmentId;
  final String moduleId;
  final bool isCompleted;
  final int timeSpentMinutes;
  final DateTime? completedAt;
  final int score;
  final DateTime lastAccessedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  TrainingProgress({
    required this.id,
    required this.enrollmentId,
    required this.moduleId,
    required this.isCompleted,
    required this.timeSpentMinutes,
    this.completedAt,
    required this.score,
    required this.lastAccessedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  factory TrainingProgress.fromJson(Map<String, dynamic> json) => _$TrainingProgressFromJson(json);
  Map<String, dynamic> toJson() => _$TrainingProgressToJson(this);
}

class TrainingStats {
  final int totalCourses;
  final int activeEnrollments;
  final int completedCourses;
  final double averageRating;
  final int totalTrainingHours;
  final Map<String, int> coursesByCategory;
  final Map<String, int> enrollmentsByDepartment;

  TrainingStats({
    required this.totalCourses,
    required this.activeEnrollments,
    required this.completedCourses,
    required this.averageRating,
    required this.totalTrainingHours,
    required this.coursesByCategory,
    required this.enrollmentsByDepartment,
  });
}
