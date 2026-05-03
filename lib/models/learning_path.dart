class LearningPath {
  final String id;
  final String employeeId;
  final String title;
  final String description;
  final String skillsTargeted;
  final String difficultyLevel;
  final int estimatedDuration;
  final double progressPercentage;
  final String status;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<LearningModule> modules;

  LearningPath({
    required this.id,
    required this.employeeId,
    required this.title,
    required this.description,
    required this.skillsTargeted,
    required this.difficultyLevel,
    required this.estimatedDuration,
    required this.progressPercentage,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    required this.modules,
  });

  factory LearningPath.fromMap(Map<String, dynamic> map) {
    return LearningPath(
      id: map['id'],
      employeeId: map['employee_id'],
      title: map['title'],
      description: map['description'],
      skillsTargeted: map['skills_targeted'],
      difficultyLevel: map['difficulty_level'],
      estimatedDuration: map['estimated_duration'],
      progressPercentage: map['progress_percentage'],
      status: map['status'],
      createdAt: DateTime.parse(map['created_at']),
      updatedAt: DateTime.parse(map['updated_at']),
      modules: (map['modules'] as List<dynamic>?)
          ?.map((m) => LearningModule.fromMap(m))
          .toList() ?? [],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'employee_id': employeeId,
      'title': title,
      'description': description,
      'skills_targeted': skillsTargeted,
      'difficulty_level': difficultyLevel,
      'estimated_duration': estimatedDuration,
      'progress_percentage': progressPercentage,
      'status': status,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'modules': modules.map((m) => m.toMap()).toList(),
    };
  }
}

class LearningModule {
  final String id;
  final String learningPathId;
  final String title;
  final String contentType;
  final String contentUrl;
  final double difficulty;
  final int estimatedTime;
  final String prerequisites;
  final String status;
  final double score;
  final DateTime? completedAt;

  LearningModule({
    required this.id,
    required this.learningPathId,
    required this.title,
    required this.contentType,
    required this.contentUrl,
    required this.difficulty,
    required this.estimatedTime,
    required this.prerequisites,
    required this.status,
    required this.score,
    this.completedAt,
  });

  factory LearningModule.fromMap(Map<String, dynamic> map) {
    return LearningModule(
      id: map['id'],
      learningPathId: map['learning_path_id'],
      title: map['title'],
      contentType: map['content_type'],
      contentUrl: map['content_url'],
      difficulty: map['difficulty'],
      estimatedTime: map['estimated_time'],
      prerequisites: map['prerequisites'],
      status: map['status'],
      score: map['score'],
      completedAt: map['completed_at'] != null ? DateTime.parse(map['completed_at']) : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'learning_path_id': learningPathId,
      'title': title,
      'content_type': contentType,
      'content_url': contentUrl,
      'difficulty': difficulty,
      'estimated_time': estimatedTime,
      'prerequisites': prerequisites,
      'status': status,
      'score': score,
      'completed_at': completedAt?.toIso8601String(),
    };
  }

  bool get isCompleted => status == 'completed';
  bool get isInProgress => status == 'in_progress';
  bool get isNotStarted => status == 'not_started';
}

class SkillGap {
  final String skill;
  final double currentLevel;
  final double requiredLevel;
  final double gap;
  final int priority;

  SkillGap({
    required this.skill,
    required this.currentLevel,
    required this.requiredLevel,
    required this.gap,
    required this.priority,
  });

  factory SkillGap.fromMap(Map<String, dynamic> map) {
    return SkillGap(
      skill: map['skill'],
      currentLevel: map['current_level'],
      requiredLevel: map['required_level'],
      gap: map['gap'],
      priority: map['priority'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'skill': skill,
      'current_level': currentLevel,
      'required_level': requiredLevel,
      'gap': gap,
      'priority': priority,
    };
  }
}

class LearningAnalytics {
  final int totalModulesCompleted;
  final String averageScore;
  final int totalTimeSpent;
  final double completionRate;

  LearningAnalytics({
    required this.totalModulesCompleted,
    required this.averageScore,
    required this.totalTimeSpent,
    required this.completionRate,
  });

  factory LearningAnalytics.fromMap(Map<String, dynamic> map) {
    return LearningAnalytics(
      totalModulesCompleted: map['total_modules_completed'],
      averageScore: map['average_score'],
      totalTimeSpent: map['total_time_spent'],
      completionRate: map['completion_rate'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'total_modules_completed': totalModulesCompleted,
      'average_score': averageScore,
      'total_time_spent': totalTimeSpent,
      'completion_rate': completionRate,
    };
  }
}

class LearningRecommendation {
  final String type;
  final String title;
  final String description;
  final String priority;

  LearningRecommendation({
    required this.type,
    required this.title,
    required this.description,
    required this.priority,
  });

  factory LearningRecommendation.fromMap(Map<String, dynamic> map) {
    return LearningRecommendation(
      type: map['type'],
      title: map['title'],
      description: map['description'],
      priority: map['priority'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'type': type,
      'title': title,
      'description': description,
      'priority': priority,
    };
  }
}
