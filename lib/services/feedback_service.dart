import 'dart:async';
import 'package:hr360/services/unified_database_service.dart';
import 'package:hr360/models/feedback_model.dart';
import 'package:hr360/services/notifications_service.dart';

class FeedbackService {
  final UnifiedDatabaseService _database = UnifiedDatabaseService();

  // Submit feedback
  Future<void> submitFeedback({
    required String userId,
    required String feedback,
    required int rating,
    String? category,
  }) async {
    try {
      final feedbackModel = FeedbackModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        userId: userId,
        feedback: feedback,
        rating: rating,
        category: category ?? 'General',
        createdAt: DateTime.now(),
      );
      
      await _database.insertFeedback(feedbackModel.toMap());
      
      // Notify User
      try {
        await NotificationsService().createNotification(
          employeeId: userId,
          title: 'Feedback Submitted',
          message: 'Thank you for your feedback! We appreciate your input.',
          type: 'success',
          referenceId: feedbackModel.id,
        );
      } catch (e) {
        // Silently fail notification
      }
    } catch (e) {
      throw Exception('Failed to submit feedback: $e');
    }
  }

  // Get all feedback
  Future<List<FeedbackModel>> getAllFeedback() async {
    try {
      final feedbackData = await _database.getAllFeedback();
      return feedbackData.map((data) => FeedbackModel.fromMap(data)).toList();
    } catch (e) {
      throw Exception('Failed to get feedback: $e');
    }
  }

  // Get feedback by user
  Future<List<FeedbackModel>> getFeedbackByUser(String userId) async {
    try {
      final feedbackData = await _database.getFeedbackByUser(userId);
      return feedbackData.map((data) => FeedbackModel.fromMap(data)).toList();
    } catch (e) {
      throw Exception('Failed to get user feedback: $e');
    }
  }
}
