


enum ReviewStatus { goalSetting, selfReview, managerReview, completed }

class PerformanceReview {
  final String id;
  final String employeeId;
  final String reviewerId;
  final String cycle; // '2026-Q1'
  final ReviewStatus status;
  final Map<String, double> ratings; // { 'Communication': 4.0, 'Technical': 5.0 }
  final double overallRating;
  final String comments;
  final DateTime createdAt;
  final DateTime updatedAt;

  PerformanceReview({
    required this.id,
    required this.employeeId,
    required this.reviewerId,
    required this.cycle,
    required this.status,
    required this.ratings,
    required this.overallRating,
    required this.comments,
    required this.createdAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'employeeId': employeeId,
    'reviewerId': reviewerId,
    'cycle': cycle,
    'status': status.name,
    'ratings': ratings.toString(), // JSON Encode in real implementation
    'overallRating': overallRating,
    'comments': comments,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory PerformanceReview.fromJson(Map<String, dynamic> json) {
    return PerformanceReview(
      id: json['id'],
      employeeId: json['employeeId'],
      reviewerId: json['reviewerId'],
      cycle: json['cycle'],
      status: ReviewStatus.values.firstWhere((e) => e.name == json['status'], orElse: () => ReviewStatus.goalSetting),
      ratings: _parseRatings(json['ratings']),
      overallRating: json['overallRating'] ?? 0.0,
      comments: json['comments'] ?? '',
      createdAt: DateTime.parse(json['createdAt']),
      updatedAt: DateTime.parse(json['updatedAt']),
    );
  }

  static Map<String, double> _parseRatings(dynamic input) {
    // Placeholder parsing
    return {}; 
  }
}

class PerformanceFeedback {
  final String id;
  final String reviewId;
  final String providerId;
  final String relationship; // 'Peer', 'Report', 'Manager'
  final String comments;
  final double rating;
  final DateTime submittedAt;

  PerformanceFeedback({
    required this.id,
    required this.reviewId,
    required this.providerId,
    required this.relationship,
    required this.comments,
    required this.rating,
    required this.submittedAt,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'reviewId': reviewId,
    'providerId': providerId,
    'relationship': relationship,
    'comments': comments,
    'rating': rating,
    'submittedAt': submittedAt.toIso8601String(),
  };

  factory PerformanceFeedback.fromJson(Map<String, dynamic> json) => PerformanceFeedback(
    id: json['id'],
    reviewId: json['reviewId'],
    providerId: json['providerId'],
    relationship: json['relationship'],
    comments: json['comments'],
    rating: json['rating'],
    submittedAt: DateTime.parse(json['submittedAt']),
  );
}
