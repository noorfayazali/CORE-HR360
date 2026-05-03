import 'dart:convert';
import 'package:hr360/services/database_service.dart';
import 'package:hr360/services/notifications_service.dart';
import 'package:hr360/utils/logger.dart';

class VRTrainingService {
  final DatabaseService _databaseService = DatabaseService();

  Future<void> initialize() async {
    await _databaseService.initialize();
    await _createVRTrainingTables();
  }

  Future<void> _createVRTrainingTables() async {
    await _databaseService.db.execute('''
      CREATE TABLE IF NOT EXISTS vr_training_sessions (
        id TEXT PRIMARY KEY,
        employee_id TEXT,
        scenario_type TEXT,
        title TEXT,
        description TEXT,
        duration_minutes INTEGER,
        difficulty_level TEXT,
        safety_requirements TEXT,
        equipment_needed TEXT,
        status TEXT,
        score REAL,
        completion_time INTEGER,
        started_at TEXT,
        completed_at TEXT,
        performance_metrics TEXT,
        feedback TEXT
      )
    ''');

    await _databaseService.db.execute('''
      CREATE TABLE IF NOT EXISTS vr_scenarios (
        id TEXT PRIMARY KEY,
        title TEXT,
        category TEXT,
        description TEXT,
        difficulty_level TEXT,
        estimated_duration INTEGER,
        learning_objectives TEXT,
        safety_warnings TEXT,
        equipment_requirements TEXT,
        is_active INTEGER DEFAULT 1
      )
    ''');

    await _databaseService.db.execute('''
      CREATE TABLE IF NOT EXISTS vr_performance_data (
        id TEXT PRIMARY KEY,
        session_id TEXT,
        employee_id TEXT,
        metric_type TEXT,
        metric_value REAL,
        timestamp TEXT,
        FOREIGN KEY (session_id) REFERENCES vr_training_sessions (id)
      )
    ''');
  }

  Future<List<Map<String, dynamic>>> getAvailableVRScenarios() async {
    final scenarios = await _databaseService.db.query(
      'vr_scenarios',
      where: 'is_active = ?',
      whereArgs: [1],
      orderBy: 'difficulty_level ASC',
    );
    return scenarios;
  }

  Future<Map<String, dynamic>> startVRSession(
      String employeeId, String scenarioId) async {
    try {
      final scenario = await _databaseService.db.query(
        'vr_scenarios',
        where: 'id = ?',
        whereArgs: [scenarioId],
      );

      if (scenario.isEmpty) {
        throw Exception('VR scenario not found');
      }

      final sessionId = DateTime.now().millisecondsSinceEpoch.toString();
      final sessionData = {
        'id': sessionId,
        'employee_id': employeeId,
        'scenario_type': scenario.first['category'],
        'title': scenario.first['title'],
        'description': scenario.first['description'],
        'duration_minutes': scenario.first['estimated_duration'],
        'difficulty_level': scenario.first['difficulty_level'],
        'safety_requirements': scenario.first['safety_warnings'],
        'equipment_needed': scenario.first['equipment_requirements'],
        'status': 'in_progress',
        'score': 0.0,
        'completion_time': 0,
        'started_at': DateTime.now().toIso8601String(),
        'completed_at': null,
        'performance_metrics': jsonEncode({}),
        'feedback': '',
      };

      await _databaseService.db.insert('vr_training_sessions', sessionData);

      return sessionData;
    } catch (e) {
      Logger.error('Failed to start VR session', e);
      rethrow;
    }
  }

  Future<void> updateVRSessionProgress(
    String sessionId,
    double score,
    int completionTime,
    Map<String, dynamic> performanceMetrics,
  ) async {
    // Get session info for notification and state check
    try {
      final sessionInfo = await _databaseService.db.query(
        'vr_training_sessions',
        columns: ['employee_id', 'title', 'status'],
        where: 'id = ?',
        whereArgs: [sessionId],
      );

      final isCompleted = score >= 70.0;
      final newStatus = isCompleted ? 'completed' : 'failed';
      String? employeeId;
      String? sessionTitle;
      bool wasCompleted = false;

      if (sessionInfo.isNotEmpty) {
        employeeId = sessionInfo.first['employee_id'] as String?;
        sessionTitle = sessionInfo.first['title'] as String?;
        wasCompleted = sessionInfo.first['status'] == 'completed';
      }

      await _databaseService.db.update(
        'vr_training_sessions',
        {
          'score': score,
          'completion_time': completionTime,
          'performance_metrics': jsonEncode(performanceMetrics),
          'completed_at': DateTime.now().toIso8601String(),
          'status': newStatus,
        },
        where: 'id = ?',
        whereArgs: [sessionId],
      );

      // Record performance data points
      for (final entry in performanceMetrics.entries) {
        await _databaseService.db.insert('vr_performance_data', {
          'id': DateTime.now().millisecondsSinceEpoch.toString(),
          'session_id': sessionId,
          'employee_id': 'current_employee', // Would be passed from context
          'metric_type': entry.key,
          'metric_value': entry.value is num ? (entry.value as num).toDouble() : 0.0,
          'timestamp': DateTime.now().toIso8601String(),
        });
      }

      // Notify if newly completed
      if (isCompleted && !wasCompleted && employeeId != null) {
        try {
          await NotificationsService().createNotification(
            employeeId: employeeId,
            title: 'Training Completed',
            message: 'You have successfully completed the VR module: ${sessionTitle ?? "Training"}',
            type: 'success',
            referenceId: sessionId,
          );
        } catch (e) {
          Logger.error('Failed to send training notification: $e');
        }
      }
    } catch (e) {
      Logger.error('Error in updateVRSessionProgress: $e');
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> getEmployeeVRSessions(String employeeId) async {
    final sessions = await _databaseService.db.query(
      'vr_training_sessions',
      where: 'employee_id = ?',
      whereArgs: [employeeId],
      orderBy: 'started_at DESC',
    );
    return sessions;
  }

  Future<Map<String, dynamic>> getVRPerformanceAnalytics(String employeeId) async {
    final sessions = await getEmployeeVRSessions(employeeId);

    if (sessions.isEmpty) {
      return {
        'total_sessions': 0,
        'completed_sessions': 0,
        'average_score': 0.0,
        'total_training_time': 0,
        'completion_rate': 0.0,
        'performance_trends': [],
      };
    }

    final completedSessions = sessions.where((s) => s['status'] == 'completed').toList();
    final totalScore = completedSessions.fold<double>(0, (sum, s) => sum + (s['score'] as num));
    final totalTime = sessions.fold<int>(0, (sum, s) => sum + ((s['completion_time'] as num?)?.toInt() ?? 0));

    return {
      'total_sessions': sessions.length,
      'completed_sessions': completedSessions.length,
      'average_score': completedSessions.isNotEmpty ? totalScore / completedSessions.length : 0.0,
      'total_training_time': totalTime,
      'completion_rate': sessions.isNotEmpty ? completedSessions.length / sessions.length * 100 : 0.0,
      'performance_trends': _calculatePerformanceTrends(sessions),
    };
  }

  List<Map<String, dynamic>> _calculatePerformanceTrends(List<Map<String, dynamic>> sessions) {
    final trends = <Map<String, dynamic>>[];
    final sortedSessions = sessions.where((s) => s['status'] == 'completed').toList()
      ..sort((a, b) => DateTime.parse(a['completed_at']).compareTo(DateTime.parse(b['completed_at'])));

    for (int i = 0; i < sortedSessions.length; i++) {
      trends.add({
        'session_number': i + 1,
        'score': sortedSessions[i]['score'],
        'completion_time': sortedSessions[i]['completion_time'],
        'date': sortedSessions[i]['completed_at'],
      });
    }

    return trends;
  }

  Future<void> submitSessionFeedback(String sessionId, String feedback) async {
    await _databaseService.db.update(
      'vr_training_sessions',
      {'feedback': feedback},
      where: 'id = ?',
      whereArgs: [sessionId],
    );
  }

  Future<List<Map<String, dynamic>>> getRecommendedVRScenarios(String employeeId) async {
    final analytics = await getVRPerformanceAnalytics(employeeId);
    final completedScenarios = await _databaseService.db.query(
      'vr_training_sessions',
      where: 'employee_id = ? AND status = ?',
      whereArgs: [employeeId, 'completed'],
      columns: ['scenario_type'],
    );

    final completedTypes = completedScenarios.map((s) => s['scenario_type']).toSet();

    final allScenarios = await getAvailableVRScenarios();
    final recommended = allScenarios.where((scenario) {
      final scenarioType = scenario['category'];
      final difficulty = scenario['difficulty_level'];

      // Recommend scenarios not yet completed or higher difficulty if performing well
      if (!completedTypes.contains(scenarioType)) return true;

      final avgScore = analytics['average_score'] as double;
      return avgScore >= 80.0 && _isHigherDifficulty(difficulty, completedTypes);
    }).toList();

    return recommended.take(5).toList(); // Limit to 5 recommendations
  }

  bool _isHigherDifficulty(String difficulty, Set<dynamic> completedTypes) {
    // Simple difficulty comparison - could be enhanced
    return difficulty == 'Advanced';
  }

  Future<void> initializeDefaultScenarios() async {
    final defaultScenarios = [
      {
        'id': 'safety_training_001',
        'title': 'Emergency Evacuation Procedures',
        'category': 'Safety',
        'description': 'Learn proper emergency evacuation procedures in a virtual office environment',
        'difficulty_level': 'Beginner',
        'estimated_duration': 15,
        'learning_objectives': 'Identify emergency exits, Follow evacuation routes, Assist others safely',
        'safety_warnings': 'Practice in safe environment only',
        'equipment_requirements': 'VR headset, motion controllers',
      },
      {
        'id': 'leadership_training_001',
        'title': 'Team Leadership Simulation',
        'category': 'Leadership',
        'description': 'Experience leadership scenarios in virtual team settings',
        'difficulty_level': 'Intermediate',
        'estimated_duration': 30,
        'learning_objectives': 'Communication, Decision making, Conflict resolution',
        'safety_warnings': 'None',
        'equipment_requirements': 'VR headset',
      },
      {
        'id': 'technical_training_001',
        'title': 'Equipment Maintenance VR',
        'category': 'Technical',
        'description': 'Virtual hands-on equipment maintenance training',
        'difficulty_level': 'Advanced',
        'estimated_duration': 45,
        'learning_objectives': 'Equipment operation, Maintenance procedures, Safety protocols',
        'safety_warnings': 'Virtual simulation only - not real equipment',
        'equipment_requirements': 'VR headset, haptic gloves',
      },
    ];

    for (final scenario in defaultScenarios) {
      await _databaseService.db.insert('vr_scenarios', scenario);
    }
  }
}
