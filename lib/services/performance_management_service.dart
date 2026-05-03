
import 'package:hr360/models/performance_review.dart';
import 'package:hr360/services/unified_database_service.dart';


class PerformanceManagementService {
  final UnifiedDatabaseService _dbService = UnifiedDatabaseService();

  Future<void> createReviewCycle(PerformanceReview review) async {
    final db = await _dbService.database;
    await db.insert('performance_reviews', review.toJson());
  }

  Future<PerformanceReview?> getReview(String id) async {
    final db = await _dbService.database;
    final results = await db.query('performance_reviews', where: 'id = ?', whereArgs: [id]);
    if (results.isEmpty) return null;
    return PerformanceReview.fromJson(results.first);
  }

  Future<void> submitFeedback(PerformanceFeedback feedback) async {
    final db = await _dbService.database;
    await db.insert('performance_feedback', feedback.toJson());
  }

  Future<List<PerformanceReview>> getEmployeeReviews(String employeeId) async {
    final db = await _dbService.database;
    final results = await db.query(
      'performance_reviews', 
      where: 'employeeId = ?', 
      whereArgs: [employeeId],
      orderBy: 'createdAt DESC'
    );
    return results.map((e) => PerformanceReview.fromJson(e)).toList();
  }

  Future<void> updateReviewStatus(String id, ReviewStatus status) async {
    final db = await _dbService.database;
    await db.update(
      'performance_reviews',
      {'status': status.name, 'updatedAt': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
