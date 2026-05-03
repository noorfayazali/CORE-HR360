import 'dart:convert';

class PerformanceGoal {
  final String id;
  final String employeeId;
  final String title;
  final String description;
  final double target;
  final double current;
  final String unit;
  final DateTime deadline;
  final String status;
  final List<String> tags;

  PerformanceGoal({
    required this.id,
    required this.employeeId,
    required this.title,
    required this.description,
    required this.target,
    required this.current,
    required this.unit,
    required this.deadline,
    this.status = 'active',
    this.tags = const [],
  });

  factory PerformanceGoal.fromJson(Map<String, dynamic> json) {
    return PerformanceGoal(
      id: json['id'] as String,
      employeeId: json['employeeId'] as String? ?? 'EMP001', // Fallback for backward compatibility
      title: json['title'] as String,
      description: json['description'] as String,
      target: (json['target'] as num).toDouble(),
      current: (json['current'] as num).toDouble(),
      unit: json['unit'] as String,
      deadline: DateTime.parse(json['deadline'] as String),
      status: json['status'] as String? ?? 'active',
      tags: json['tags'] is String
          ? List<String>.from(jsonDecode(json['tags'] as String))
          : List<String>.from(json['tags'] as List? ?? []),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'employeeId': employeeId,
        'title': title,
        'description': description,
        'target': target,
        'current': current,
        'unit': unit,
        'deadline': deadline.toIso8601String(),
        'status': status,
        'tags': jsonEncode(tags),
      };

  double get progress => (current / target) * 100;
  bool get isOverdue => deadline.isBefore(DateTime.now()) && current < target;
}

class PerformanceReview {
  final String id;
  final String employeeId;
  final String reviewerId;
  final DateTime reviewDate;
  final double overallRating;
  final Map<String, double> ratings;
  final String comments;
  final String actionItems;
  final String status;

  PerformanceReview({
    required this.id,
    required this.employeeId,
    required this.reviewerId,
    required this.reviewDate,
    required this.overallRating,
    required this.ratings,
    required this.comments,
    required this.actionItems,
    this.status = 'pending',
  });

  factory PerformanceReview.fromJson(Map<String, dynamic> json) {
    return PerformanceReview(
      id: json['id'] as String,
      employeeId: json['employeeId'] as String,
      reviewerId: json['reviewerId'] as String,
      reviewDate: DateTime.parse(json['reviewDate'] as String),
      overallRating: (json['overallRating'] as num).toDouble(),
      ratings: json['ratings'] is String
          ? Map<String, double>.from(jsonDecode(json['ratings'] as String))
          : Map<String, double>.from(json['ratings'] as Map? ?? {}),
      comments: json['comments'] as String,
      actionItems: json['actionItems'] as String,
      status: json['status'] as String? ?? 'pending',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'employeeId': employeeId,
        'reviewerId': reviewerId,
        'reviewDate': reviewDate.toIso8601String(),
        'overallRating': overallRating,
        'ratings': jsonEncode(ratings),
        'comments': comments,
        'actionItems': actionItems,
        'status': status,
      };
}
