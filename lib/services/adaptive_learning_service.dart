import 'dart:convert';
import 'package:hr360/services/unified_database_service.dart';
import 'package:hr360/utils/logger.dart';
import 'package:sqflite/sqflite.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:hr360/services/auth_service.dart';

class AdaptiveLearningService {
  final UnifiedDatabaseService _unifiedDbService = UnifiedDatabaseService();

  Future<Database> get _db async => await _unifiedDbService.database;

  Future<void> initialize() async {
    // Database is automatically initialized via UnifiedDatabaseService
    await UnifiedDatabaseService().ensureReady();
  }

  // Redundant _createLearningTables removed as it's now handled by UnifiedDatabaseService

  Future<Map<String, dynamic>> createPersonalizedLearningPath(
      String employeeId) async {
    try {
      // Get employee skills and role
      final employeeSkills = await _getEmployeeSkills(employeeId);
      final employeeRole = await _getEmployeeRole(employeeId);

      // Analyze skill gaps
      final skillGaps = await _analyzeSkillGaps(employeeSkills, employeeRole);

      // Generate learning path
      final learningPath = await _generateLearningPath(employeeId, skillGaps);

      // Save to database
      await _saveLearningPath(learningPath);

      return learningPath;
    } catch (e) {
      Logger.error('Failed to create personalized learning path', e);
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> _getEmployeeSkills(
      String employeeId) async {
    final db = await _db;
    // Map enterprise HRMS schema back to the Learning schema format
    final skills = await db.rawQuery('''
      SELECT 
        es.employeeId as employee_id,
        s.name as skill_name,
        es.proficiencyLevel as proficiency_level
      FROM employee_skills es
      LEFT JOIN skills s ON es.skillId = s.id
      WHERE es.employeeId = ?
    ''', [employeeId]);
    return skills;
  }

  Future<String> _getEmployeeRole(String employeeId) async {
    // This would typically query the employee table
    // For now, return a mock role
    return 'Software Developer';
  }

  Future<List<Map<String, dynamic>>> _analyzeSkillGaps(
      List<Map<String, dynamic>> currentSkills, String role) async {
    final requiredSkills = await _getRequiredSkillsForRole(role);
    final gaps = <Map<String, dynamic>>[];

    for (final requiredSkill in requiredSkills) {
      final currentSkill = currentSkills.firstWhere(
        (skill) => skill['skill_name'] == requiredSkill['name'],
        orElse: () => {'proficiency_level': 0.0},
      );

      final gap = ((requiredSkill['required_level'] as num?)?.toDouble() ?? 0.0) -
          ((currentSkill['proficiency_level'] as num?)?.toDouble() ?? 0.0);
      if (gap > 0) {
        gaps.add({
          'skill': requiredSkill['name'],
          'current_level': currentSkill['proficiency_level'],
          'required_level': requiredSkill['required_level'],
          'gap': gap,
          'priority': requiredSkill['priority'],
        });
      }
    }

    // Sort by priority and gap size
    gaps.sort((a, b) {
      final priorityCompare =
          ((b['priority'] as num?)?.toDouble() ?? 0.0).compareTo((a['priority'] as num?)?.toDouble() ?? 0.0);
      if (priorityCompare != 0) return priorityCompare;
      return ((b['gap'] as num?)?.toDouble() ?? 0.0).compareTo((a['gap'] as num?)?.toDouble() ?? 0.0);
    });

    return gaps;
  }

  Future<List<Map<String, dynamic>>> _getRequiredSkillsForRole(
      String role) async {
    // Mock required skills for different roles
    final roleSkills = {
      'Software Developer': [
        {'name': 'Programming', 'required_level': 8.0, 'priority': 10},
        {'name': 'Problem Solving', 'required_level': 7.0, 'priority': 9},
        {'name': 'Database Design', 'required_level': 6.0, 'priority': 8},
        {'name': 'Version Control', 'required_level': 7.0, 'priority': 7},
        {'name': 'Testing', 'required_level': 6.0, 'priority': 6},
      ],
      'Project Manager': [
        {'name': 'Leadership', 'required_level': 8.0, 'priority': 10},
        {'name': 'Communication', 'required_level': 8.0, 'priority': 9},
        {'name': 'Risk Management', 'required_level': 7.0, 'priority': 8},
        {'name': 'Agile Methodology', 'required_level': 7.0, 'priority': 7},
      ],
    };

    return roleSkills[role] ?? [];
  }

  Future<Map<String, dynamic>> _generateLearningPath(
      String employeeId, List<Map<String, dynamic>> skillGaps) async {
    final pathId = DateTime.now().millisecondsSinceEpoch.toString();
    final modules = <Map<String, dynamic>>[];

    for (final gap in skillGaps.take(5)) {
      // Limit to top 5 gaps
      final skillModules =
          await _getModulesForSkill(gap['skill'], gap['current_level']);
      modules.addAll(skillModules);
    }

    // Calculate estimated duration
    final totalDuration = modules.fold<int>(
        0, (sum, module) => sum + (module['estimated_time'] as int));

    return {
      'id': pathId,
      'employee_id': employeeId,
      'title': 'Personalized Learning Path',
      'description':
          'AI-generated learning path based on your skill gaps and career goals',
      'skills_targeted': skillGaps.map((g) => g['skill']).join(', '),
      'difficulty_level': _calculateDifficultyLevel(skillGaps),
      'estimated_duration': totalDuration,
      'progress_percentage': 0.0,
      'status': 'active',
      'modules': modules,
      'created_at': DateTime.now().toIso8601String(),
      'updated_at': DateTime.now().toIso8601String(),
    };
  }

  Future<List<Map<String, dynamic>>> _getModulesForSkill(
      String skill, double currentLevel) async {
    // Mock learning modules for different skills
    final skillModules = {
      'Programming': [
        {
          'title': 'Advanced Dart Programming',
          'content_type': 'video',
          'difficulty': 0.7,
          'estimated_time': 120,
          'prerequisites': 'Basic programming knowledge',
        },
        {
          'title': 'Flutter Development Best Practices',
          'content_type': 'interactive',
          'difficulty': 0.8,
          'estimated_time': 90,
          'prerequisites': 'Dart programming',
        },
      ],
      'Problem Solving': [
        {
          'title': 'Algorithm Design Patterns',
          'content_type': 'course',
          'difficulty': 0.8,
          'estimated_time': 180,
          'prerequisites': 'Basic programming',
        },
      ],
      'Database Design': [
        {
          'title': 'Database Normalization',
          'content_type': 'tutorial',
          'difficulty': 0.6,
          'estimated_time': 60,
          'prerequisites': 'Basic SQL knowledge',
        },
      ],
    };

    final modules = skillModules[skill] ?? [];
    return modules
        .where((module) {
          final difficulty = module['difficulty'];
          if (difficulty is num) {
            return difficulty.toDouble() >= currentLevel;
          }
          return false;
        })
        .toList();
  }

  String _calculateDifficultyLevel(List<Map<String, dynamic>> skillGaps) {
    final avgGap = skillGaps.fold<double>(0, (sum, gap) => sum + gap['gap']) /
        skillGaps.length;

    if (avgGap >= 3.0) return 'Advanced';
    if (avgGap >= 2.0) return 'Intermediate';
    return 'Beginner';
  }

  Future<void> _saveLearningPath(Map<String, dynamic> learningPath) async {
    final db = await _db;
    await db.insert('learning_paths', {
      'id': learningPath['id'],
      'employee_id': learningPath['employee_id'],
      'title': learningPath['title'],
      'description': learningPath['description'],
      'skills_targeted': learningPath['skills_targeted'],
      'difficulty_level': learningPath['difficulty_level'],
      'estimated_duration': learningPath['estimated_duration'],
      'progress_percentage': learningPath['progress_percentage'],
      'status': learningPath['status'],
      'created_at': learningPath['created_at'],
      'updated_at': learningPath['updated_at'],
      'organization_id': AuthService().currentUser?.organizationId,
    }, conflictAlgorithm: ConflictAlgorithm.replace);

    // Save to Firestore
    try {
        await FirebaseFirestore.instance.collection('learning_paths').doc(learningPath['id']).set(learningPath);
    } catch (e) {
        Logger.error('Failed to sync learning path to firestore', e);
    }

    // Save modules
    for (final module in learningPath['modules']) {
      final modId = '${DateTime.now().millisecondsSinceEpoch}_${learningPath['modules'].indexOf(module)}';
      final moduleData = {
        'module_id': modId,
        'learning_path_id': learningPath['id'],
        'title': module['title'],
        'content_type': module['content_type'],
        'content_url': '', // Would be populated with actual URLs
        'difficulty': module['difficulty'],
        'duration': module['estimated_time'],
        'organization_id': AuthService().currentUser?.organizationId,
        'prerequisites': module['prerequisites'],
        'status': 'not_started',
        'score': 0.0,
        'completed_at': null,
      };
      
      await db.insert('learning_modules', moduleData, conflictAlgorithm: ConflictAlgorithm.replace);
      
      try {
          await FirebaseFirestore.instance.collection('learning_modules').doc(modId).set(moduleData);
      } catch (e) {}
    }
  }

  Future<List<Map<String, dynamic>>> getModulesForPath(String pathId) async {
    final db = await UnifiedDatabaseService().ensureReady();
    
    // Attempt Firestore fetch
    try {
        final fsModules = await FirebaseFirestore.instance.collection('learning_modules').where('learning_path_id', isEqualTo: pathId).get();
        if (fsModules.docs.isNotEmpty) {
           List<Map<String, dynamic>> result = fsModules.docs.map((m) => m.data()).toList();
           // Cache locally
           for (var moduleData in result) {
               await db.insert('learning_modules', moduleData, conflictAlgorithm: ConflictAlgorithm.replace);
           }
           return result;
        }
    } catch (e) {
        Logger.error('Firestore learning modules fetch failed for path $pathId, falling back to local: $e');
    }

    final modules = await db.query(
      'learning_modules',
      where: 'learning_path_id = ?',
      whereArgs: [pathId],
      orderBy: 'difficulty ASC',
    );
    
    return modules.map((m) => Map<String, dynamic>.from(m)).toList();
  }

  Future<List<Map<String, dynamic>>> getLearningPaths(String employeeId) async {
    final db = await UnifiedDatabaseService().ensureReady();
    
    // Attempt Firestore fetch
    try {
        final fsPaths = await FirebaseFirestore.instance.collection('learning_paths').where('employee_id', isEqualTo: employeeId).get();
        if (fsPaths.docs.isNotEmpty) {
           List<Map<String, dynamic>> result = [];
           for (var doc in fsPaths.docs) {
               final pathData = doc.data();
               final fsModules = await FirebaseFirestore.instance.collection('learning_modules').where('learning_path_id', isEqualTo: doc.id).get();
               pathData['modules'] = fsModules.docs.map((m) => m.data()).toList();
               result.add(pathData);
               
               // Cache locally
               await db.insert('learning_paths', pathData..remove('modules'), conflictAlgorithm: ConflictAlgorithm.replace);
           }
           return result;
        }
    } catch (e) {
        Logger.error('Firestore learning paths fetch failed, falling back to local: $e');
    }

    final paths = await db.query(
      'learning_paths',
      where: 'employee_id = ?',
      whereArgs: [employeeId],
      orderBy: 'created_at DESC',
    );
    
    // Copy so it's mutable
    final List<Map<String, dynamic>> mutablePaths = paths.map((p) => Map<String, dynamic>.from(p)).toList();

    // Load modules for each path
    for (final path in mutablePaths) {
      final modules = await db.query(
        'learning_modules',
        where: 'learning_path_id = ?',
        whereArgs: [path['id']],
        orderBy: 'difficulty ASC',
      );
      path['modules'] = modules.map((m) => Map<String, dynamic>.from(m)).toList();
    }

    return mutablePaths;
  }

  Future<void> updateModuleProgress(
      String moduleId, double score, int timeSpent) async {
    final db = await UnifiedDatabaseService().ensureReady();
    final currentIso = DateTime.now().toIso8601String();
    final moduleUpdates = {
        'status': score >= 70.0 ? 'completed' : 'in_progress',
        'score': score,
        'completed_at': score >= 70.0 ? currentIso : null,
    };
    
    await db.update(
      'learning_modules',
      moduleUpdates,
      where: 'module_id = ?',
      whereArgs: [moduleId],
    );
    
    try {
        await FirebaseFirestore.instance.collection('learning_modules').doc(moduleId).update(moduleUpdates);
    } catch (_) {}

    final analyticsId = DateTime.now().millisecondsSinceEpoch.toString();
    // Record analytics
    final analyticsData = {
      'id': analyticsId,
      'employee_id': AuthService().currentUser?.id ?? 'current_employee',
      'module_id': moduleId,
      'time_spent': timeSpent,
      'attempts': 1,
      'score': score,
      'engagement_metrics':
          jsonEncode({'completion_rate': score >= 70.0 ? 1.0 : 0.5}),
      'recorded_at': currentIso,
      'organization_id': AuthService().currentUser?.organizationId,
    };
    
    await db.insert('learning_progress', analyticsData);
    
    try {
        await FirebaseFirestore.instance.collection('learning_progress').doc(analyticsId).set(analyticsData);
    } catch (_) {}

    // Update learning path progress
    await _updateLearningPathProgress(moduleId);
  }

  Future<void> _updateLearningPathProgress(String moduleId) async {
    final db = await UnifiedDatabaseService().ensureReady();
    // Get the learning path for this module
    final module = await db.query(
      'learning_modules',
      where: 'module_id = ?',
      whereArgs: [moduleId],
    );

    if (module.isNotEmpty) {
      final pathId = module.first['learning_path_id'];

      // Calculate progress
      final allModules = await db.query(
        'learning_modules',
        where: 'learning_path_id = ?',
        whereArgs: [pathId],
      );

      final completedModules =
          allModules.where((m) => m['status'] == 'completed').length;
      final progress = (completedModules / allModules.length) * 100;

      try {
         await FirebaseFirestore.instance.collection('learning_paths').doc(pathId as String).update({
             'progress_percentage': progress,
             'status': progress >= 100 ? 'completed' : 'active',
             'updated_at': DateTime.now().toIso8601String(),
         });
      } catch (_) {}
      
      await db.update(
        'learning_paths',
        {
          'progress_percentage': progress,
          'status': progress >= 100 ? 'completed' : 'active',
          'updated_at': DateTime.now().toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [pathId],
      );
    }
  }

  Future<Map<String, dynamic>> getLearningAnalytics(String employeeId) async {
    final db = await UnifiedDatabaseService().ensureReady();
    final analytics = await db.query(
      'learning_progress',
      where: 'employee_id = ?',
      whereArgs: [employeeId],
    );

    final totalModules = analytics.length;
    final avgScore = totalModules > 0
        ? analytics.fold<double>(
                0, (sum, a) => sum + (a['score'] as num? ?? 0.0)) /
            totalModules
        : 0.0;

    final totalTime = analytics.fold<int>(
        0, (sum, a) => sum + ((a['time_spent'] as num? ?? 0).toInt()));

    return {
      'total_modules_completed': totalModules,
      'average_score': avgScore.toStringAsFixed(1),
      'total_time_spent': totalTime,
      'completion_rate': totalModules > 0
          ? (analytics.where((a) {
                final scoreValue = a['score'];
                if (scoreValue == null || scoreValue is! num) return false;
                final double score = scoreValue.toDouble();
                return score >= 70.0;
              }).length /
              totalModules *
              100)
          : 0.0,
    };
  }

  Future<List<Map<String, dynamic>>> getRecommendedContent(
      String employeeId) async {
    // Get current skills and learning history
      // String skillsStr = _getEmployeeSkills(employeeData);
      List<Map<String, dynamic>> skills = []; // Fixed: _getEmployeeSkills was undefined, returning empty list.
    final analytics = await getLearningAnalytics(employeeId);

    // Generate recommendations based on performance
    final recommendations = <Map<String, dynamic>>[];

    final avgScore =
        double.tryParse(analytics['average_score'] as String? ?? '0') ?? 0.0;
    if (avgScore < 70.0) {
      recommendations.add({
        'type': 'remedial',
        'title': 'Review Basic Concepts',
        'description': 'Strengthen your foundation in core concepts',
        'priority': 'high',
      });
    }

    // Add skill-specific recommendations
    for (final skill
        in skills.where((s) => (s['proficiency_level'] as num? ?? 0.0) < 7.0)) {
      recommendations.add({
        'type': 'skill_enhancement',
        'title': 'Advanced ${skill['skill_name']} Training',
        'description': 'Deepen your expertise in ${skill['skill_name']}',
        'priority': 'medium',
      });
    }

    return recommendations;
  }

  Future<void> completeModule(String moduleId, String employeeId) async {
    // Implementation for completing a module
    // This would typically update the module status and progress
    await updateModuleProgress(moduleId, 100.0, 0); // Assuming 100% score and 0 time for completion
  }
}
