import 'dart:convert';
import 'package:hr360/services/database_service.dart';
import 'package:hr360/services/notifications_service.dart';
import 'package:hr360/utils/logger.dart';

class WellnessChallenge {
  final String id;
  final String title;
  final String description;
  final String category;
  final DateTime startDate;
  final DateTime endDate;
  final int targetParticipants;
  final int currentParticipants;
  final Map<String, dynamic> rules;
  final List<String> rewards;
  final bool isActive;

  WellnessChallenge({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.startDate,
    required this.endDate,
    required this.targetParticipants,
    required this.currentParticipants,
    required this.rules,
    required this.rewards,
    required this.isActive,
  });

  factory WellnessChallenge.fromJson(Map<String, dynamic> json) {
    return WellnessChallenge(
      id: json['id'],
      title: json['title'],
      description: json['description'],
      category: json['category'],
      startDate: DateTime.parse(json['start_date']),
      endDate: DateTime.parse(json['end_date']),
      targetParticipants: json['target_participants'],
      currentParticipants: json['current_participants'],
      rules: json['rules'],
      rewards: List<String>.from(json['rewards']),
      isActive: json['is_active'],
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'category': category,
    'start_date': startDate.toIso8601String(),
    'end_date': endDate.toIso8601String(),
    'target_participants': targetParticipants,
    'current_participants': currentParticipants,
    'rules': rules,
    'rewards': rewards,
    'is_active': isActive,
  };
}

class WellnessProgress {
  final String id;
  final String employeeId;
  final String challengeId;
  final double progress;
  final int points;
  final Map<String, dynamic> achievements;
  final DateTime lastUpdated;
  final bool isCompleted;

  WellnessProgress({
    required this.id,
    required this.employeeId,
    required this.challengeId,
    required this.progress,
    required this.points,
    required this.achievements,
    required this.lastUpdated,
    required this.isCompleted,
  });

  factory WellnessProgress.fromJson(Map<String, dynamic> json) {
    return WellnessProgress(
      id: json['id'],
      employeeId: json['employee_id'],
      challengeId: json['challenge_id'],
      progress: json['progress'].toDouble(),
      points: json['points'],
      achievements: json['achievements'],
      lastUpdated: DateTime.parse(json['last_updated']),
      isCompleted: json['is_completed'],
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'employee_id': employeeId,
    'challenge_id': challengeId,
    'progress': progress,
    'points': points,
    'achievements': achievements,
    'last_updated': lastUpdated.toIso8601String(),
    'is_completed': isCompleted,
  };
}

class WellnessService {
  final DatabaseService _databaseService = DatabaseService();

  Future<void> initialize() async {
    await _databaseService.initialize();
    await _createWellnessTables();
    await _seedDefaultChallenges();
  }

  Future<void> _createWellnessTables() async {
    await _databaseService.db.execute('''
      CREATE TABLE IF NOT EXISTS wellness_challenges (
        id TEXT PRIMARY KEY,
        title TEXT,
        description TEXT,
        category TEXT,
        start_date TEXT,
        end_date TEXT,
        target_participants INTEGER,
        current_participants INTEGER,
        rules TEXT,
        rewards TEXT,
        is_active INTEGER
      )
    ''');

    await _databaseService.db.execute('''
      CREATE TABLE IF NOT EXISTS wellness_progress (
        id TEXT PRIMARY KEY,
        employee_id TEXT,
        challenge_id TEXT,
        progress REAL,
        points INTEGER,
        achievements TEXT,
        last_updated TEXT,
        is_completed INTEGER,
        FOREIGN KEY (challenge_id) REFERENCES wellness_challenges (id)
      )
    ''');

    await _databaseService.db.execute('''
      CREATE TABLE IF NOT EXISTS wellness_participants (
        id TEXT PRIMARY KEY,
        employee_id TEXT,
        challenge_id TEXT,
        joined_at TEXT,
        FOREIGN KEY (challenge_id) REFERENCES wellness_challenges (id)
      )
    ''');

    await _databaseService.db.execute('''
      CREATE TABLE IF NOT EXISTS wellness_stats (
        id TEXT PRIMARY KEY,
        employee_id TEXT,
        total_challenges_completed INTEGER,
        total_points_earned INTEGER,
        current_streak INTEGER,
        longest_streak INTEGER,
        favorite_category TEXT,
        last_updated TEXT
      )
    ''');
  }

  Future<void> _seedDefaultChallenges() async {
    final existingChallenges = await _databaseService.db.query('wellness_challenges');
    if (existingChallenges.isNotEmpty) return;

    final defaultChallenges = [
      {
        'id': 'step-challenge-001',
        'title': '10,000 Steps Daily',
        'description': 'Walk 10,000 steps every day for 30 days',
        'category': 'fitness',
        'start_date': DateTime.now().toIso8601String(),
        'end_date': DateTime.now().add(const Duration(days: 30)).toIso8601String(),
        'target_participants': 50,
        'current_participants': 0,
        'rules': jsonEncode({
          'daily_goal': 10000,
          'tracking_method': 'pedometer',
          'verification': 'self_report'
        }),
        'rewards': ['Fitness Tracker', 'Healthy Snack Basket', 'Extra Day Off'],
        'is_active': 1,
      },
      {
        'id': 'meditation-challenge-001',
        'title': 'Mindful Minutes',
        'description': 'Practice mindfulness meditation for 10 minutes daily',
        'category': 'mental_health',
        'start_date': DateTime.now().toIso8601String(),
        'end_date': DateTime.now().add(const Duration(days: 21)).toIso8601String(),
        'target_participants': 30,
        'current_participants': 0,
        'rules': jsonEncode({
          'daily_goal': 10,
          'tracking_method': 'app',
          'verification': 'self_report'
        }),
        'rewards': ['Meditation Cushion', 'Wellness Book', 'Spa Voucher'],
        'is_active': 1,
      },
      {
        'id': 'hydration-challenge-001',
        'title': 'Hydration Hero',
        'description': 'Drink 8 glasses of water daily for 14 days',
        'category': 'health',
        'start_date': DateTime.now().toIso8601String(),
        'end_date': DateTime.now().add(const Duration(days: 14)).toIso8601String(),
        'target_participants': 40,
        'current_participants': 0,
        'rules': jsonEncode({
          'daily_goal': 8,
          'tracking_method': 'app',
          'verification': 'self_report'
        }),
        'rewards': ['Reusable Water Bottle', 'Healthy Snack', 'Wellness Points'],
        'is_active': 1,
      },
    ];

    for (final challenge in defaultChallenges) {
      await _databaseService.db.insert('wellness_challenges', challenge);
    }
  }

  Future<List<Map<String, dynamic>>> getActiveChallenges() async {
    try {
      final challenges = await _databaseService.db.query(
        'wellness_challenges',
        where: 'is_active = ?',
        whereArgs: [1],
        orderBy: 'start_date DESC',
      );

      return challenges.map((challenge) => {
        'id': challenge['id'],
        'title': challenge['title'],
        'description': challenge['description'],
        'category': challenge['category'],
        'start_date': challenge['start_date'],
        'end_date': challenge['end_date'],
        'target_participants': challenge['target_participants'],
        'current_participants': challenge['current_participants'],
        'rules': jsonDecode(challenge['rules'] as String),
        'rewards': jsonDecode(challenge['rewards'] as String),
        'is_active': challenge['is_active'] == 1,
      }).toList();
    } catch (e) {
      Logger.error('Failed to get active challenges: $e');
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> getUserProgress(String employeeId) async {
    try {
      final progress = await _databaseService.db.query(
        'wellness_progress',
        where: 'employee_id = ?',
        whereArgs: [employeeId],
        orderBy: 'last_updated DESC',
      );

      return progress.map((p) => {
        'id': p['id'],
        'employee_id': p['employee_id'],
        'challenge_id': p['challenge_id'],
        'progress': p['progress'],
        'points': p['points'],
        'achievements': jsonDecode(p['achievements'] as String),
        'last_updated': p['last_updated'],
        'is_completed': p['is_completed'] == 1,
      }).toList();
    } catch (e) {
      Logger.error('Failed to get user progress', e);
      rethrow;
    }
  }

  Future<Map<String, dynamic>> getWellnessStats(String employeeId) async {
    try {
      final stats = await _databaseService.db.query(
        'wellness_stats',
        where: 'employee_id = ?',
        whereArgs: [employeeId],
        limit: 1,
      );

      if (stats.isNotEmpty) {
        final stat = stats.first;
        return {
          'total_challenges_completed': stat['total_challenges_completed'],
          'total_points_earned': stat['total_points_earned'],
          'current_streak': stat['current_streak'],
          'longest_streak': stat['longest_streak'],
          'favorite_category': stat['favorite_category'],
          'last_updated': stat['last_updated'],
        };
      }

      // Return default stats if none exist
      return {
        'total_challenges_completed': 0,
        'total_points_earned': 0,
        'current_streak': 0,
        'longest_streak': 0,
        'favorite_category': 'fitness',
        'last_updated': DateTime.now().toIso8601String(),
      };
    } catch (e) {
      Logger.error('Failed to get wellness stats', e);
      rethrow;
    }
  }

  Future<void> joinChallenge(String employeeId, String challengeId) async {
    try {
      // Check if already joined
      final existing = await _databaseService.db.query(
        'wellness_participants',
        where: 'employee_id = ? AND challenge_id = ?',
        whereArgs: [employeeId, challengeId],
      );

      if (existing.isNotEmpty) {
        throw Exception('Already joined this challenge');
      }

      // Add participant
      await _databaseService.db.insert('wellness_participants', {
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'employee_id': employeeId,
        'challenge_id': challengeId,
        'joined_at': DateTime.now().toIso8601String(),
      });

      // Update participant count
      await _databaseService.db.rawUpdate(
        'UPDATE wellness_challenges SET current_participants = current_participants + 1 WHERE id = ?',
        [challengeId],
      );

      // Create initial progress
      await _databaseService.db.insert('wellness_progress', {
        'id': '${employeeId}_$challengeId',
        'employee_id': employeeId,
        'challenge_id': challengeId,
        'progress': 0.0,
        'points': 0,
        'achievements': jsonEncode({}),
        'last_updated': DateTime.now().toIso8601String(),
        'is_completed': 0,
      });

      // Update stats
      await _updateWellnessStats(employeeId);

      // Notify Employee
      try {
        await NotificationsService().createNotification(
          employeeId: employeeId,
          title: 'Challenge Joined!',
          message: 'You have successfully joined the wellness challenge.',
          type: 'success',
          referenceId: challengeId,
        );
      } catch (e) {
        Logger.error('Failed to send notification: $e');
      }
    } catch (e) {
      Logger.error('Failed to join challenge', e);
      rethrow;
    }
  }

  Future<void> updateProgress(String employeeId, String challengeId, double progress, int points) async {
    try {
      final progressId = '${employeeId}_$challengeId';
      final isCompleted = progress >= 1.0;

      // Check previous completion status to avoid duplicate notifications
      final existingProgress = await _databaseService.db.query(
        'wellness_progress',
        columns: ['is_completed'],
        where: 'id = ?',
        whereArgs: [progressId],
      );
      
      final wasCompleted = existingProgress.isNotEmpty && existingProgress.first['is_completed'] == 1;

      await _databaseService.db.update(
        'wellness_progress',
        {
          'progress': progress,
          'points': points,
          'last_updated': DateTime.now().toIso8601String(),
          'is_completed': isCompleted ? 1 : 0,
        },
        where: 'id = ?',
        whereArgs: [progressId],
      );

      // Update stats
      await _updateWellnessStats(employeeId);

      // Notify if newly completed
      if (isCompleted && !wasCompleted) {
        try {
          await NotificationsService().createNotification(
            employeeId: employeeId,
            title: 'Challenge Completed!',
            message: 'Congratulations! You have completed a wellness challenge.',
            type: 'success',
            referenceId: challengeId,
          );
        } catch (e) {
          Logger.error('Failed to send completion notification: $e');
        }
      }
    } catch (e) {
      Logger.error('Failed to update progress', e);
      rethrow;
    }
  }

  Future<void> _updateWellnessStats(String employeeId) async {
    try {
      final progress = await getUserProgress(employeeId);
      final completedChallenges = progress.where((p) => p['is_completed'] == true).length;
      final totalPoints = progress.fold(0, (sum, p) => sum + (p['points'] as int));

      // Calculate streaks (simplified)
      final currentStreak = _calculateCurrentStreak(progress);
      final longestStreak = _calculateLongestStreak(progress);

      // Find favorite category
      final favoriteCategory = await _calculateFavoriteCategory(progress);

      final statsData = {
        'employee_id': employeeId,
        'total_challenges_completed': completedChallenges,
        'total_points_earned': totalPoints,
        'current_streak': currentStreak,
        'longest_streak': longestStreak,
        'favorite_category': favoriteCategory,
        'last_updated': DateTime.now().toIso8601String(),
      };

      final existing = await _databaseService.db.query(
        'wellness_stats',
        where: 'employee_id = ?',
        whereArgs: [employeeId],
        limit: 1,
      );

      if (existing.isNotEmpty) {
        await _databaseService.db.update(
          'wellness_stats',
          statsData,
          where: 'employee_id = ?',
          whereArgs: [employeeId],
        );
      } else {
        statsData['id'] = DateTime.now().millisecondsSinceEpoch.toString();
        await _databaseService.db.insert('wellness_stats', statsData);
      }
    } catch (e) {
      Logger.error('Failed to update wellness stats', e);
      rethrow;
    }
  }

  int _calculateCurrentStreak(List<Map<String, dynamic>> progress) {
    // Simplified streak calculation
    final completedProgress = progress.where((p) => p['is_completed'] == true).toList();
    if (completedProgress.isEmpty) return 0;

    completedProgress.sort((a, b) => DateTime.parse(b['last_updated']).compareTo(DateTime.parse(a['last_updated'])));

    int streak = 0;
    DateTime? lastDate;

    for (final p in completedProgress) {
      final date = DateTime.parse(p['last_updated']);
      final dateOnly = DateTime(date.year, date.month, date.day);

      if (lastDate == null) {
        streak = 1;
        lastDate = dateOnly;
      } else if (lastDate.difference(dateOnly).inDays == 1) {
        streak++;
        lastDate = dateOnly;
      } else if (dateOnly == lastDate) {
        // Same day, continue
        continue;
      } else {
        break;
      }
    }

    return streak;
  }

  int _calculateLongestStreak(List<Map<String, dynamic>> progress) {
    // Simplified longest streak calculation
    return _calculateCurrentStreak(progress); // For now, same as current
  }

  Future<String> _calculateFavoriteCategory(List<Map<String, dynamic>> progress) async {
    // Get challenge categories for completed challenges
    final categories = <String, int>{};

    for (final p in progress) {
      if (p['is_completed'] == true) {
        final challenge = await _databaseService.db.query(
          'wellness_challenges',
          where: 'id = ?',
          whereArgs: [p['challenge_id']],
          limit: 1,
        );

        if (challenge.isNotEmpty) {
          final category = challenge.first['category'] as String;
          categories[category] = (categories[category] ?? 0) + 1;
        }
      }
    }

    if (categories.isEmpty) return 'fitness';

    return categories.entries.reduce((a, b) => a.value > b.value ? a : b).key;
  }

  Future<List<Map<String, dynamic>>> getLeaderboard(String challengeId) async {
    try {
      final leaderboard = await _databaseService.db.rawQuery('''
        SELECT wp.employee_id, wp.progress, wp.points, wp.is_completed,
               e.name as employee_name, e.department
        FROM wellness_progress wp
        JOIN employees e ON wp.employee_id = e.id
        WHERE wp.challenge_id = ?
        ORDER BY wp.progress DESC, wp.points DESC
        LIMIT 10
      ''', [challengeId]);

      return leaderboard.map((entry) => {
        'employee_id': entry['employee_id'],
        'employee_name': entry['employee_name'],
        'department': entry['department'],
        'progress': entry['progress'],
        'points': entry['points'],
        'is_completed': entry['is_completed'] == 1,
      }).toList();
    } catch (e) {
      Logger.error('Failed to get leaderboard', e);
      rethrow;
    }
  }

  Future<void> createChallenge(Map<String, dynamic> challengeData) async {
    try {
      final challenge = {
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'title': challengeData['title'],
        'description': challengeData['description'],
        'category': challengeData['category'],
        'start_date': challengeData['start_date'],
        'end_date': challengeData['end_date'],
        'target_participants': challengeData['target_participants'],
        'current_participants': 0,
        'rules': jsonEncode(challengeData['rules']),
        'rewards': jsonEncode(challengeData['rewards']),
        'is_active': 1,
      };

      await _databaseService.db.insert('wellness_challenges', challenge);
    } catch (e) {
      Logger.error('Failed to create challenge', e);
      rethrow;
    }
  }

  Future<void> logWellnessActivity(String employeeId, String activityType, Map<String, dynamic> data) async {
    try {
      // This could be extended to log various wellness activities
      // For now, it's a placeholder for future expansion
      Logger.info('Wellness activity logged: $activityType for employee $employeeId with data: $data');
    } catch (e) {
      Logger.error('Failed to log wellness activity', e);
      rethrow;
    }
  }
}
