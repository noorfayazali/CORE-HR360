import 'dart:convert';
import 'package:hr360/services/database_service.dart';
import 'package:hr360/utils/logger.dart';

class SentimentAnalysisService {
  final DatabaseService _databaseService = DatabaseService();

  Future<void> initialize() async {
    await _databaseService.initialize();
    await _createSentimentTables();
  }

  Future<void> _createSentimentTables() async {
    await _databaseService.db.execute('''
      CREATE TABLE IF NOT EXISTS sentiment_analytics (
        id TEXT PRIMARY KEY,
        employee_id TEXT,
        average_sentiment REAL,
        total_analyses INTEGER,
        dominant_sentiment TEXT,
        sentiment_distribution TEXT,
        insights TEXT,
        last_updated TEXT
      )
    ''');

    await _databaseService.db.execute('''
      CREATE TABLE IF NOT EXISTS mood_history (
        id TEXT PRIMARY KEY,
        employee_id TEXT,
        mood_score REAL,
        factors TEXT,
        recorded_at TEXT,
        source TEXT
      )
    ''');

    await _databaseService.db.execute('''
      CREATE TABLE IF NOT EXISTS text_sentiment_analysis (
        id TEXT PRIMARY KEY,
        employee_id TEXT,
        text_content TEXT,
        sentiment_score REAL,
        sentiment_label TEXT,
        analyzed_at TEXT
      )
    ''');
  }

  Future<Map<String, dynamic>> getEmployeeSentimentAnalytics(String employeeId) async {
    try {
      final analytics = await _databaseService.db.query(
        'sentiment_analytics',
        where: 'employee_id = ?',
        whereArgs: [employeeId],
        limit: 1,
      );

      if (analytics.isNotEmpty) {
        final data = analytics.first;
        return {
          'average_sentiment': (data['average_sentiment'] as num?)?.toDouble() ?? 0.5,
          'total_analyses': (data['total_analyses'] as int?) ?? 0,
          'dominant_sentiment': (data['dominant_sentiment'] as String?) ?? 'neutral',
          'sentiment_distribution': jsonDecode((data['sentiment_distribution'] as String?) ?? '{}'),
          'insights': jsonDecode((data['insights'] as String?) ?? '[]'),
        };
      }

      // Return default analytics if none exist
      return {
        'average_sentiment': 0.5,
        'total_analyses': 0,
        'dominant_sentiment': 'neutral',
        'sentiment_distribution': {'positive': 0, 'neutral': 0, 'negative': 0},
        'insights': [],
      };
    } catch (e) {
      Logger.error('Failed to get sentiment analytics', e);
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> getMoodHistory(String employeeId) async {
    try {
      final history = await _databaseService.db.query(
        'mood_history',
        where: 'employee_id = ?',
        whereArgs: [employeeId],
        orderBy: 'recorded_at DESC',
        limit: 30, // Last 30 entries
      );

      return history.map((entry) => {
        'id': (entry['id'] as String?) ?? '',
        'mood_score': (entry['mood_score'] as num?)?.toDouble() ?? 0.5,
        'factors': jsonDecode((entry['factors'] as String?) ?? '[]'),
        'recorded_at': (entry['recorded_at'] as String?) ?? '',
        'source': (entry['source'] as String?) ?? 'unknown',
      }).toList();
    } catch (e) {
      Logger.error('Failed to get mood history', e);
      rethrow;
    }
  }

  Future<Map<String, dynamic>> analyzeTextSentiment(String text, String employeeId) async {
    try {
      // Simple sentiment analysis (in a real app, this would use an AI service)
      final sentimentScore = _calculateSentimentScore(text);
      final sentimentLabel = _getSentimentLabel(sentimentScore);

      // Save analysis
      await _databaseService.db.insert('text_sentiment_analysis', {
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'employee_id': employeeId,
        'text_content': text,
        'sentiment_score': sentimentScore,
        'sentiment_label': sentimentLabel,
        'analyzed_at': DateTime.now().toIso8601String(),
      });

      // Update analytics
      await _updateSentimentAnalytics(employeeId);

      return {
        'sentiment_score': sentimentScore,
        'sentiment_label': sentimentLabel,
        'analyzed_at': DateTime.now().toIso8601String(),
      };
    } catch (e) {
      Logger.error('Failed to analyze text sentiment', e);
      rethrow;
    }
  }

  double _calculateSentimentScore(String text) {
    // Simple keyword-based sentiment analysis
    final positiveWords = ['good', 'great', 'excellent', 'amazing', 'wonderful', 'happy', 'positive', 'love', 'like', 'best'];
    final negativeWords = ['bad', 'terrible', 'awful', 'horrible', 'sad', 'negative', 'hate', 'dislike', 'worst', 'problem'];

    final lowerText = text.toLowerCase();
    int positiveCount = 0;
    int negativeCount = 0;

    for (final word in positiveWords) {
      positiveCount += word.allMatches(lowerText).length;
    }

    for (final word in negativeWords) {
      negativeCount += word.allMatches(lowerText).length;
    }

    final totalWords = positiveCount + negativeCount;
    if (totalWords == 0) return 0.5; // Neutral

    return positiveCount / totalWords;
  }

  String _getSentimentLabel(double score) {
    if (score >= 0.6) return 'positive';
    if (score <= 0.4) return 'negative';
    return 'neutral';
  }

  Future<void> recordMoodManually(String employeeId, double moodScore, List<String> factors) async {
    try {
      await _databaseService.db.insert('mood_history', {
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'employee_id': employeeId,
        'mood_score': moodScore,
        'factors': jsonEncode(factors),
        'recorded_at': DateTime.now().toIso8601String(),
        'source': 'manual',
      });

      // Update analytics
      await _updateSentimentAnalytics(employeeId);
    } catch (e) {
      Logger.error('Failed to record mood manually', e);
      rethrow;
    }
  }

  Future<void> _updateSentimentAnalytics(String employeeId) async {
    try {
      // Get all sentiment data
      final moodHistory = await getMoodHistory(employeeId);
      final textAnalyses = await _databaseService.db.query(
        'text_sentiment_analysis',
        where: 'employee_id = ?',
        whereArgs: [employeeId],
      );

      // Calculate average sentiment
      final allScores = <double>[];
      allScores.addAll(moodHistory.map((m) => m['mood_score'] as double));
      allScores.addAll(textAnalyses.map((t) => t['sentiment_score'] as double));

      final averageSentiment = allScores.isNotEmpty
          ? allScores.reduce((a, b) => a + b) / allScores.length
          : 0.5;

      // Calculate distribution
      final positive = allScores.where((s) => s >= 0.6).length;
      final neutral = allScores.where((s) => s > 0.4 && s < 0.6).length;
      final negative = allScores.where((s) => s <= 0.4).length;
      final total = allScores.length;

      final distribution = {
        'positive': total > 0 ? (positive / total * 100).round() : 0,
        'neutral': total > 0 ? (neutral / total * 100).round() : 0,
        'negative': total > 0 ? (negative / total * 100).round() : 0,
      };

      // Determine dominant sentiment
      String dominantSentiment = 'neutral';
      if (distribution['positive']! > distribution['neutral']! &&
          distribution['positive']! > distribution['negative']!) {
        dominantSentiment = 'positive';
      } else if (distribution['negative']! > distribution['neutral']!) {
        dominantSentiment = 'negative';
      }

      // Generate insights
      final insights = _generateInsights(moodHistory, textAnalyses, averageSentiment);

      // Save or update analytics
      final existing = await _databaseService.db.query(
        'sentiment_analytics',
        where: 'employee_id = ?',
        whereArgs: [employeeId],
        limit: 1,
      );

      final analyticsData = {
        'employee_id': employeeId,
        'average_sentiment': averageSentiment,
        'total_analyses': total,
        'dominant_sentiment': dominantSentiment,
        'sentiment_distribution': jsonEncode(distribution),
        'insights': jsonEncode(insights),
        'last_updated': DateTime.now().toIso8601String(),
      };

      if (existing.isNotEmpty) {
        await _databaseService.db.update(
          'sentiment_analytics',
          analyticsData,
          where: 'employee_id = ?',
          whereArgs: [employeeId],
        );
      } else {
        analyticsData['id'] = DateTime.now().millisecondsSinceEpoch.toString();
        await _databaseService.db.insert('sentiment_analytics', analyticsData);
      }
    } catch (e) {
      Logger.error('Failed to update sentiment analytics', e);
      rethrow;
    }
  }

  List<String> _generateInsights(List<Map<String, dynamic>> moodHistory, List<Map<String, dynamic>> textAnalyses, double averageSentiment) {
    final insights = <String>[];

    if (moodHistory.length < 5) {
      insights.add('More mood tracking data needed for better insights');
    }

    if (averageSentiment >= 0.7) {
      insights.add('Your overall sentiment is very positive! Keep up the good work.');
    } else if (averageSentiment <= 0.3) {
      insights.add('Consider discussing any concerns with your supervisor or HR.');
    }

    // Check for trends
    if (moodHistory.length >= 7) {
      final recentMoods = moodHistory.take(7).map((m) => m['mood_score'] as double).toList();
      final trend = recentMoods.first - recentMoods.last;

      if (trend > 0.2) {
        insights.add('Your mood has been trending downward recently. Consider stress management techniques.');
      } else if (trend < -0.2) {
        insights.add('Your mood has been improving! Keep maintaining positive habits.');
      }
    }

    return insights;
  }
}
