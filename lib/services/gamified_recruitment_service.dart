import 'dart:convert';
import 'package:hr360/services/unified_database_service.dart';

class GamifiedRecruitmentService {
  final UnifiedDatabaseService _databaseService = UnifiedDatabaseService();

  Future<void> initialize() async {
    await _createTables();
  }

  Future<void> _createTables() async {
    await _databaseService.db.execute('''
      CREATE TABLE IF NOT EXISTS recruitment_challenges (
        id TEXT PRIMARY KEY,
        position TEXT,
        department TEXT,
        difficulty TEXT,
        questions TEXT,
        time_limit INTEGER,
        rewards TEXT,
        created_at TEXT
      )
    ''');

    await _databaseService.db.execute('''
      CREATE TABLE IF NOT EXISTS challenge_results (
        id TEXT PRIMARY KEY,
        challenge_id TEXT,
        candidate_id TEXT,
        score REAL,
        passed BOOLEAN,
        badges TEXT,
        next_steps TEXT,
        completed_at TEXT
      )
    ''');
  }

  Future<Map<String, dynamic>> createChallenge({
    required String position,
    required String department,
    required String difficulty,
  }) async {
    final challengeId = DateTime.now().millisecondsSinceEpoch.toString();
    final questions = _generateQuestions(difficulty);
    final timeLimit = _getTimeLimit(difficulty);
    final rewards = _calculateRewards(difficulty);

    final challenge = {
      'id': challengeId,
      'position': position,
      'department': department,
      'difficulty': difficulty,
      'questions': jsonEncode(questions),
      'time_limit': timeLimit,
      'rewards': jsonEncode(rewards),
      'created_at': DateTime.now().toIso8601String(),
    };

    await _databaseService.db.insert('recruitment_challenges', challenge);
    return {
      ...challenge,
      'questions': questions,
      'rewards': rewards,
    };
  }

  List<Map<String, dynamic>> _generateQuestions(String difficulty) {
    final questionCount = difficulty == 'easy'
        ? 5
        : difficulty == 'medium'
            ? 8
            : 12;
    final List<Map<String, dynamic>> questions = [];

    // Technical questions
    final List<Map<String, dynamic>> technicalQuestions = [
      {
        'id': 'tech_1',
        'question': 'What is the difference between REST and GraphQL?',
        'type': 'multiple_choice',
        'options': [
          'REST is faster',
          'GraphQL is more flexible',
          'Both are same',
          'REST is outdated'
        ],
        'correct_answer': 1,
        'points': 20,
        'category': 'technical'
      },
      {
        'id': 'tech_2',
        'question': 'Explain the concept of microservices architecture',
        'type': 'coding',
        'points': 30,
        'category': 'technical'
      },
      {
        'id': 'tech_3',
        'question': 'How would you optimize a slow database query?',
        'type': 'multiple_choice',
        'options': ['Add more indexes', 'Use caching', 'Both', 'None'],
        'correct_answer': 2,
        'points': 25,
        'category': 'technical'
      }
    ];

    // Soft skills questions
    final List<Map<String, dynamic>> softSkillsQuestions = [
      {
        'id': 'soft_1',
        'question': 'How do you handle conflicts in a team?',
        'type': 'scenario',
        'points': 15,
        'category': 'soft_skills'
      },
      {
        'id': 'soft_2',
        'question':
            'Describe a time when you had to learn a new technology quickly',
        'type': 'scenario',
        'points': 20,
        'category': 'soft_skills'
      }
    ];

    // Combine and select random questions
    final allQuestions = [...technicalQuestions, ...softSkillsQuestions];

    for (int i = 0; i < questionCount && i < allQuestions.length; i++) {
      final question = Map<String, dynamic>.from(allQuestions[i]);
      question['id'] = '${question['id']}_${i + 1}';
      questions.add(question);
    }

    return questions;
  }

  int _getTimeLimit(String difficulty) {
    return difficulty == 'easy'
        ? 30
        : difficulty == 'medium'
            ? 45
            : 60;
  }

  Map<String, dynamic> _calculateRewards(String difficulty) {
    return {
      'points': difficulty == 'easy'
          ? 100
          : difficulty == 'medium'
              ? 250
              : 500,
      'badges': _getBadgesForDifficulty(difficulty),
      'experience': difficulty == 'easy'
          ? 50
          : difficulty == 'medium'
              ? 100
              : 200,
      'unlock_next_level': true,
    };
  }

  List<String> _getBadgesForDifficulty(String difficulty) {
    switch (difficulty) {
      case 'easy':
        return ['Beginner', 'Quick Learner'];
      case 'medium':
        return ['Intermediate', 'Problem Solver'];
      case 'hard':
        return ['Expert', 'Code Master', 'Tech Guru'];
      default:
        return [];
    }
  }

  Future<Map<String, dynamic>> evaluateChallenge(String challengeId,
      String candidateId, Map<String, dynamic> responses) async {
    final challenge = await _databaseService.db.query(
      'recruitment_challenges',
      where: 'id = ?',
      whereArgs: [challengeId],
    );

    if (challenge.isEmpty) {
      throw Exception('Challenge not found');
    }

    final challengeData = challenge.first;
    final questions = jsonDecode(challengeData['questions'] as String);
    final score = _calculateDetailedScore(questions, responses);

    final badges =
        _determineBadges(score, challengeData['difficulty'] as String);
    final nextSteps = _determineNextSteps(score);

    final resultId = DateTime.now().millisecondsSinceEpoch.toString();
    final result = {
      'id': resultId,
      'challenge_id': challengeId,
      'candidate_id': candidateId,
      'score': score,
      'passed': score >= 70,
      'badges': jsonEncode(badges),
      'next_steps': jsonEncode(nextSteps),
      'completed_at': DateTime.now().toIso8601String(),
    };

    await _databaseService.db.insert('challenge_results', result);

    return {
      ...result,
      'badges': badges,
      'next_steps': nextSteps,
    };
  }

  double _calculateDetailedScore(
      List<dynamic> questions, Map<String, dynamic> responses) {
    double totalScore = 0;
    double maxScore = 0;

    for (var question in questions) {
      final questionId = question['id'];
      final maxPoints = question['points'] as int;
      maxScore += maxPoints;

      if (responses.containsKey(questionId)) {
        final response = responses[questionId];

        if (question['type'] == 'multiple_choice') {
          if (response == question['correct_answer']) {
            totalScore += maxPoints;
          }
        } else if (question['type'] == 'coding') {
          // Simulate code evaluation
          final codeQuality = _evaluateCodeQuality(response as String);
          totalScore += maxPoints * codeQuality;
        } else {
          // Scenario-based questions
          final quality = _evaluateScenarioResponse(response as String);
          totalScore += maxPoints * quality;
        }
      }
    }

    return maxScore > 0 ? (totalScore / maxScore) * 100 : 0;
  }

  double _evaluateCodeQuality(String code) {
    // Simplified code quality evaluation
    if (code.isEmpty) {
      return 0.0;
    }

    double score = 0.5; // Base score

    // Check for good practices
    if (code.contains('function') || code.contains('class')) {
      score += 0.2;
    }
    if (code.contains('error') || code.contains('try')) {
      score += 0.1;
    }
    if (code.length > 50) {
      score += 0.1;
    }
    if (code.contains('//') || code.contains('/*')) {
      score += 0.1;
    }

    return score.clamp(0.0, 1.0);
  }

  double _evaluateScenarioResponse(String response) {
    // Simplified scenario evaluation
    if (response.isEmpty) {
      return 0.0;
    }

    double score = 0.5; // Base score

    // Check for key elements
    if (response.length > 100) {
      score += 0.2;
    }
    if (response.contains('team') || response.contains('collaborate')) {
      score += 0.1;
    }
    if (response.contains('learn') || response.contains('adapt')) {
      score += 0.1;
    }
    if (response.contains('solution') || response.contains('solve')) {
      score += 0.1;
    }

    return score.clamp(0.0, 1.0);
  }

  List<String> _determineBadges(double score, String difficulty) {
    final badges = <String>[];

    if (score >= 90) {
      badges.add('Expert');
      badges.add('Top Performer');
    } else if (score >= 80) {
      badges.add('Advanced');
      badges.add('Skilled');
    } else if (score >= 70) {
      badges.add('Proficient');
    }

    badges.addAll(_getBadgesForDifficulty(difficulty));

    return badges;
  }

  List<String> _determineNextSteps(double score) {
    if (score >= 85) {
      return ['final_interview', 'offer_letter'];
    } else if (score >= 70) {
      return ['technical_interview', 'hr_interview'];
    } else if (score >= 50) {
      return ['retry_challenge', 'additional_training'];
    } else {
      return ['not_selected', 'feedback_provided'];
    }
  }

  Future<List<Map<String, dynamic>>> getLeaderboard() async {
    final results = await _databaseService.db.query(
      'challenge_results',
      orderBy: 'score DESC',
      limit: 10,
    );

    return results
        .map((result) => {
              'candidate_id': result['candidate_id'],
              'score': result['score'],
              'badges': jsonDecode(result['badges'] as String),
              'completed_at': result['completed_at'],
            })
        .toList();
  }

  Future<Map<String, dynamic>> getCandidateProgress(String candidateId) async {
    final results = await _databaseService.db.query(
      'challenge_results',
      where: 'candidate_id = ?',
      whereArgs: [candidateId],
    );

    if (results.isEmpty) {
      return {'message': 'No challenges completed yet'};
    }

    final totalScore = results.fold(0.0, (sum, r) => sum + (r['score'] as num));
    final averageScore = totalScore / results.length;
    final badges = results
        .expand((r) => jsonDecode(r['badges'] as String))
        .toSet()
        .toList();

    return {
      'total_challenges': results.length,
      'average_score': averageScore,
      'badges': badges,
      'recent_results': results.take(5).toList(),
    };
  }

  Future<Map<String, dynamic>> getChallengeAnalytics() async {
    final results = await _databaseService.db.query('challenge_results');

    if (results.isEmpty) {
      return {'message': 'No data available'};
    }

    final totalChallenges = results.length;
    final passedChallenges = results.where((r) => r['passed'] == 1).length;
    final averageScore =
        results.fold(0.0, (sum, r) => sum + (r['score'] as num)) /
            totalChallenges;

    return {
      'total_challenges': totalChallenges,
      'passed_challenges': passedChallenges,
      'success_rate': (passedChallenges / totalChallenges * 100),
      'average_score': averageScore,
    };
  }
}
