class FeedbackModel {
  final String id;
  final String userId;
  final String feedback;
  final int rating;
  final String category;
  final DateTime createdAt;

  FeedbackModel({
    required this.id,
    required this.userId,
    required this.feedback,
    required this.rating,
    required this.category,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'feedback': feedback,
      'rating': rating,
      'category': category,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory FeedbackModel.fromMap(Map<String, dynamic> map) {
    return FeedbackModel(
      id: map['id'] as String,
      userId: map['userId'] as String,
      feedback: map['feedback'] as String,
      rating: map['rating'] as int,
      category: map['category'] as String,
      createdAt: DateTime.parse(map['createdAt'] as String),
    );
  }
}
