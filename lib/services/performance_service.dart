import 'package:flutter/foundation.dart';
import 'package:hr360/services/unified_database_service.dart';
import 'package:hr360/models/performance.dart'; 
import 'dart:convert';

class PerformanceService extends ChangeNotifier {
  static final PerformanceService instance = PerformanceService();
  
  final UnifiedDatabaseService _dbService = UnifiedDatabaseService();

  List<PerformanceGoal> _goals = [];
  List<PerformanceGoal> get goals => _goals;

  // --- Reviews ---

  Future<void> addReview(PerformanceReview review) async {
     try {
      final db = await _dbService.database;
      final data = review.toJson();
      await db.insert('performance_reviews', data);
      notifyListeners();
    } catch (e) {
      debugPrint('Error adding review: $e');
      throw e;
    }
  }

  Future<List<PerformanceReview>> fetchReviewsByEmployee(String employeeId) async {
    try {
      final db = await _dbService.database;
      final results = await db.query(
        'performance_reviews',
        where: 'employeeId = ?',
        whereArgs: [employeeId],
        orderBy: 'reviewDate DESC', 
      );
      return results.map((data) => PerformanceReview.fromJson(data)).toList();
    } catch (e) {
      debugPrint('Error fetching reviews: $e');
      return [];
    }
  }
  
  // Wrapper for UI compatibility
  List<PerformanceReview> getReviewsByEmployee(String employeeId) {
     return []; // Return empty list synchronously as we can't block here. UI should use fetch.
  }

  // --- Goals ---

  Future<void> loadGoals(String employeeId) async {
      _goals = await fetchGoalsByEmployee(employeeId);
      notifyListeners();
  }

  Future<void> addGoal(PerformanceGoal goal) async {
    try {
      final db = await _dbService.database;
      final data = goal.toJson();
      
      // Defensive: Ensure tags are encoded as String for SQLite
      if (data['tags'] is List) {
        data['tags'] = jsonEncode(data['tags']);
      }
      
      debugPrint('Adding goal to DB: $data');
      await db.insert('performance_goals', data);
      
      _goals.add(goal);
      notifyListeners();
    } catch (e) {
       debugPrint('Error adding goal: $e');
       throw e;
    }
  }

  Future<List<PerformanceGoal>> fetchGoalsByEmployee(String employeeId) async {
    try {
        final db = await _dbService.database;
        final results = await db.query(
          'performance_goals',
          where: 'employeeId = ?', 
          whereArgs: [employeeId],
        );
        return results.map((data) => PerformanceGoal.fromJson(data)).toList();
    } catch (e) {
      debugPrint('Error fetching goals: $e');
      return [];
    }
  }

  Future<void> updateGoal(PerformanceGoal updatedGoal) async {
    try {
       final db = await _dbService.database;
       final data = updatedGoal.toJson();
       
       // Defensive: Ensure tags are encoded as String for SQLite
       if (data['tags'] is List) {
         data['tags'] = jsonEncode(data['tags']);
       }

       await db.update(
         'performance_goals',
         data,
         where: 'id = ?',
         whereArgs: [updatedGoal.id],
       );
       
       final index = _goals.indexWhere((g) => g.id == updatedGoal.id);
       if (index != -1) {
         _goals[index] = updatedGoal;
       }
       notifyListeners();
    } catch (e) {
      debugPrint('Error updating goal: $e');
      throw e;
    }
  }
  
  Future<void> deleteGoal(String goalId) async {
    try {
      final db = await _dbService.database;
      await db.delete('performance_goals', where: 'id = ?', whereArgs: [goalId]);
      _goals.removeWhere((g) => g.id == goalId);
      notifyListeners();
    } catch (e) {
       debugPrint('Error deleting goal: $e');
       throw e;
    }
  }

  Future<void> updateGoalProgress(String goalId, double newProgress) async {
      try {
        final db = await _dbService.database;
        
        final goals = await db.query('performance_goals', where: 'id = ?', whereArgs: [goalId]);
        if (goals.isEmpty) return;
        
        final existingGoal = PerformanceGoal.fromJson(goals.first);
        
        String status = existingGoal.status;
        if (newProgress >= existingGoal.target) status = 'completed'; 
        
        await db.update(
          'performance_goals',
          {'current': newProgress, 'status': status}, 
          where: 'id = ?',
          whereArgs: [goalId]
        );
        
        notifyListeners();

      } catch (e) {
         debugPrint('Error updating progress: $e');
         throw e;
      }
  }
}
