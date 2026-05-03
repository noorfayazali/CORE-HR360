import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:hr360/services/unified_database_service.dart';
import 'package:hr360/utils/logger.dart';
import 'package:google_ml_kit/google_ml_kit.dart';

class VideoInterviewService {
  final UnifiedDatabaseService _databaseService = UnifiedDatabaseService();
  String? _currentRecordingPath;
  bool _isRecording = false;

  Future<void> initialize() async {
    Logger.info('VideoInterviewService: Starting initialization...');
    await _databaseService.initialize();
    await _createInterviewTable();
    // Detector will be initialized lazily or during app init
    await _initializeDetector();
    Logger.info('VideoInterviewService: Initialization completed');
  }

  // AI Detector - Nullable and lazily initialized to prevent hangs on unsupported platforms (like Windows desktop)
  FaceDetector? _faceDetector;
  bool _detectorInitialized = false;

  Future<void> _initializeDetector() async {
    if (_detectorInitialized) return;
    
    // Only initialize FaceDetector on mobile platforms where it's supported
    if (Platform.isAndroid || Platform.isIOS) {
      try {
        Logger.info('Initializing FaceDetector for mobile...');
        _faceDetector = FaceDetector(
          options: FaceDetectorOptions(
            enableClassification: true,
            enableTracking: true,
            performanceMode: FaceDetectorMode.accurate,
          ),
        );
      } catch (e) {
        Logger.error('Failed to initialize FaceDetector', e);
      }
    } else {
      Logger.info('FaceDetector skipped - not supported on this platform');
    }
    _detectorInitialized = true;
  }

  Future<Map<String, double>?> analyzeFrame(InputImage image) async {
    try {
      if (_faceDetector == null) {
        if (!_detectorInitialized) await _initializeDetector();
        if (_faceDetector == null) return null;
      }
      
      final faces = await _faceDetector!.processImage(image);
      if (faces.isEmpty) return null;

      // Analyze the largest face (assuming candidate is main subject)
      // or average of all faces? Usually just one candidate.
      final face = faces.first;

      final smile = face.smilingProbability ?? 0.0;
      final leftEye = face.leftEyeOpenProbability ?? 0.0;
      final rightEye = face.rightEyeOpenProbability ?? 0.0;

      return {
        'smile': smile,
        'leftEye': leftEye,
        'rightEye': rightEye,
      };
    } catch (e) {
      Logger.error('Frame analysis failed', e);
      return null;
    }
  }

  void dispose() {
    _faceDetector?.close();
  }

  Future<void> _createInterviewTable() async {
    await _databaseService.db.execute('''
      CREATE TABLE IF NOT EXISTS video_interviews (
        id TEXT PRIMARY KEY,
        candidate_id TEXT,
        candidate_name TEXT,
        position TEXT,
        video_path TEXT,
        duration INTEGER,
        ai_analysis TEXT,
        confidence_score REAL,
        sentiment_score REAL,
        recommendation TEXT,
        recorded_at TEXT,
        status TEXT
      )
    ''');
  }

  Future<bool> startRecording() async {
    try {
      if (_isRecording) {
        Logger.warning('Recording already in progress');
        return false;
      }

      final directory = await getApplicationDocumentsDirectory();
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      _currentRecordingPath = '${directory.path}/interview_$timestamp.mp4';
      _isRecording = true;

      Logger.info('Started video recording: $_currentRecordingPath');
      return true;
    } catch (e) {
      Logger.error('Failed to start recording', e);
      return false;
    }
  }

  Future<String?> stopRecording() async {
    try {
      if (!_isRecording || _currentRecordingPath == null) {
        Logger.warning('No active recording to stop');
        return null;
      }

      _isRecording = false;
      final path = _currentRecordingPath;
      _currentRecordingPath = null;

      Logger.info('Stopped video recording: $path');
      return path;
    } catch (e) {
      Logger.error('Failed to stop recording', e);
      return null;
    }
  }

  Future<Map<String, dynamic>> analyzeInterview(String videoPath) async {
    try {
      // Simulate AI analysis (in real implementation, this would use ML models)
      await Future.delayed(const Duration(seconds: 2)); // Simulate processing time

      // Mock AI analysis results
      final confidence = _calculateConfidenceScore();
      final sentiment = _analyzeSentiment();
      final recommendation = _generateRecommendation(confidence, sentiment);

      return {
        'confidence': '${confidence.toStringAsFixed(1)}%',
        'sentiment': sentiment,
        'recommendation': recommendation,
        'technical_score': _calculateTechnicalScore(),
        'communication_score': _calculateCommunicationScore(),
        'overall_score': ((confidence + _calculateTechnicalScore() + _calculateCommunicationScore()) / 3).toStringAsFixed(1),
      };
    } catch (e) {
      Logger.error('Failed to analyze interview', e);
      return {
        'confidence': 'N/A',
        'sentiment': 'Error',
        'recommendation': 'Analysis failed',
        'technical_score': 0.0,
        'communication_score': 0.0,
        'overall_score': '0.0',
      };
    }
  }

  double _calculateConfidenceScore() {
    // Mock confidence calculation based on various factors
    return 75.0 + (25.0 * (DateTime.now().millisecond / 1000));
  }

  String _analyzeSentiment() {
    final sentiments = ['Positive', 'Neutral', 'Negative'];
    return sentiments[DateTime.now().second % 3];
  }

  String _generateRecommendation(double confidence, String sentiment) {
    if (confidence >= 80 && sentiment == 'Positive') {
      return 'Strong candidate - Recommend for next round';
    } else if (confidence >= 60 && sentiment != 'Negative') {
      return 'Good candidate - Consider for technical interview';
    } else {
      return 'Needs improvement - Additional training recommended';
    }
  }

  double _calculateTechnicalScore() {
    return 70.0 + (20.0 * (DateTime.now().millisecond / 1000));
  }

  double _calculateCommunicationScore() {
    return 65.0 + (25.0 * (DateTime.now().millisecond / 1000));
  }

  Future<void> saveInterviewResult(
      String videoPath, 
      Map<String, dynamic> analysis, {
      String? candidateId,
      String? candidateName,
      String? position,
    }) async {
    try {
      final existingRecords = await _databaseService.db.query(
        'video_interviews',
        where: 'candidate_id = ? AND status = ?',
        whereArgs: [candidateId ?? 'unknown', 'scheduled'],
        limit: 1,
      );

      final confidenceScore = double.tryParse(analysis['confidence'].replaceAll('%', '')) ?? 0.0;
      final sentimentScore = analysis['sentiment'] == 'Positive' ? 1.0 : analysis['sentiment'] == 'Neutral' ? 0.0 : -1.0;

      final rowData = {
        'candidate_name': candidateName ?? 'Unknown Candidate', 
        'position': position ?? 'Unknown Position',
        'video_path': videoPath,
        'duration': 300, // Mock duration in seconds
        'ai_analysis': analysis.toString(),
        'confidence_score': confidenceScore,
        'sentiment_score': sentimentScore,
        'recommendation': analysis['recommendation'],
        'recorded_at': DateTime.now().toIso8601String(),
        'status': 'completed',
      };

      if (existingRecords.isNotEmpty) {
        final existingId = existingRecords.first['id'] as String;
        await _databaseService.db.update(
          'video_interviews',
          rowData,
          where: 'id = ?',
          whereArgs: [existingId],
        );
        Logger.info('Interview result updated successfully: $existingId');
      } else {
        final interviewId = DateTime.now().millisecondsSinceEpoch.toString();
        rowData['id'] = interviewId;
        rowData['candidate_id'] = candidateId ?? 'unknown';
        await _databaseService.db.insert('video_interviews', rowData);
        Logger.info('Interview result inserted successfully: $interviewId');
      }
    } catch (e) {
      Logger.error('Failed to save interview result', e);
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> getInterviewHistory(String candidateId) async {
    try {
      return await _databaseService.db.query(
        'video_interviews',
        where: 'candidate_id = ?',
        whereArgs: [candidateId],
        orderBy: 'recorded_at DESC',
      );
    } catch (e) {
      Logger.error('Failed to get interview history', e);
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getAllInterviews() async {
    try {
      return await _databaseService.db.query(
        'video_interviews',
        where: 'status = ?',
        whereArgs: ['completed'],
        orderBy: 'recorded_at DESC',
      );
    } catch (e) {
      Logger.error('Failed to get all interviews', e);
      return [];
    }
  }

  Future<Map<String, dynamic>?> getInterviewDetails(String interviewId) async {
    try {
      final results = await _databaseService.db.query(
        'video_interviews',
        where: 'id = ?',
        whereArgs: [interviewId],
      );
      return results.isNotEmpty ? results.first : null;
    } catch (e) {
      Logger.error('Failed to get interview details', e);
      return null;
    }
  }

  Future<Map<String, dynamic>> getInterviewAnalytics() async {
    try {
      final interviews = await _databaseService.db.query('video_interviews');

      final totalInterviews = interviews.length;
      final completedInterviews = interviews.where((i) => i['status'] == 'completed').length;
      final averageConfidence = interviews.isEmpty
          ? 0.0
          : interviews.fold(0.0, (sum, i) => sum + (i['confidence_score'] as num)) / interviews.length;

      final sentimentBreakdown = {
        'positive': interviews.where((i) => i['sentiment_score'] == 1.0).length,
        'neutral': interviews.where((i) => i['sentiment_score'] == 0.0).length,
        'negative': interviews.where((i) => i['sentiment_score'] == -1.0).length,
      };

      return {
        'total_interviews': totalInterviews,
        'completed_interviews': completedInterviews,
        'average_confidence': averageConfidence.toStringAsFixed(1),
        'sentiment_breakdown': sentimentBreakdown,
      };
    } catch (e) {
      Logger.error('Failed to get interview analytics', e);
      return {
        'total_interviews': 0,
        'completed_interviews': 0,
        'average_confidence': '0.0',
        'sentiment_breakdown': {'positive': 0, 'neutral': 0, 'negative': 0},
      };
    }
  }

  Future<void> deleteInterview(String interviewId) async {
    try {
      final interview = await getInterviewDetails(interviewId);
      if (interview != null && interview['video_path'] != null) {
        final file = File(interview['video_path']);
        if (await file.exists()) {
          await file.delete();
        }
      }

      await _databaseService.db.delete(
        'video_interviews',
        where: 'id = ?',
        whereArgs: [interviewId],
      );

      Logger.info('Interview deleted successfully: $interviewId');
    } catch (e) {
      Logger.error('Failed to delete interview', e);
      rethrow;
    }
  }

  bool get isRecording => _isRecording;

  // Employee Interview Methods

  /// Schedule an employee interview with HR as a participant
  Future<String> scheduleEmployeeInterview({
    required String hrId,
    required String employeeId,
    required String employeeName,
    required String position,
    required String interviewType,
    required DateTime scheduledAt,
  }) async {
    try {
      final interviewId = DateTime.now().millisecondsSinceEpoch.toString();

      await _databaseService.db.insert('video_interviews', {
        'id': interviewId,
        'hr_id': hrId, // HR person starting the interview
        'employee_id': employeeId,
        'candidate_name': employeeName,
        'position': position,
        'interview_type': interviewType,
        'scheduled_at': scheduledAt.toIso8601String(),
        'status': 'scheduled',
        'recorded_at': DateTime.now().toIso8601String(),
      });

      Logger.info('Employee interview scheduled successfully: $interviewId');
      return interviewId;
    } catch (e) {
      Logger.error('Failed to schedule employee interview', e);
      rethrow;
    }
  }

  /// Start an employee interview session with HR as participant
  Future<bool> startEmployeeInterview(String interviewId, String hrId) async {
    try {
      // Verify HR is authorized to start this interview
      final interview = await getInterviewDetails(interviewId);
      if (interview == null) {
        Logger.error('Interview not found: $interviewId');
        return false;
      }

      if (interview['hr_id'] != hrId) {
        Logger.error('HR not authorized to start this interview');
        return false;
      }

      // Update interview status to in-progress
      await _databaseService.db.update(
        'video_interviews',
        {
          'status': 'in_progress',
        },
        where: 'id = ?',
        whereArgs: [interviewId],
      );

      Logger.info('Employee interview started: $interviewId by HR: $hrId');
      return true;
    } catch (e) {
      Logger.error('Failed to start employee interview', e);
      return false;
    }
  }

  /// Analyze employee interview with enhanced AI analysis
  Future<Map<String, dynamic>> analyzeEmployeeInterview(String videoPath, String interviewType) async {
    try {
      // Simulate longer processing time for employee interviews
      await Future.delayed(const Duration(seconds: 3));

      final confidence = _calculateConfidenceScore();
      final sentiment = _analyzeSentiment();
      final performanceRating = _rateEmployeePerformance(confidence, sentiment);
      final meetingMinutes = _generateMeetingMinutes(interviewType);
      final improvementSuggestions = _generateImprovementSuggestions(confidence, sentiment);
      final developmentPlan = _generateDevelopmentPlan(improvementSuggestions);

      return {
        'confidence': '${confidence.toStringAsFixed(1)}%',
        'sentiment': sentiment,
        'performance_rating': performanceRating,
        'meeting_minutes': meetingMinutes,
        'improvement_suggestions': improvementSuggestions,
        'development_plan': developmentPlan,
        'technical_score': _calculateTechnicalScore(),
        'communication_score': _calculateCommunicationScore(),
        'leadership_score': _calculateLeadershipScore(),
        'overall_score': ((confidence + _calculateTechnicalScore() + _calculateCommunicationScore() + _calculateLeadershipScore()) / 4).toStringAsFixed(1),
      };
    } catch (e) {
      Logger.error('Failed to analyze employee interview', e);
      return {
        'confidence': 'N/A',
        'sentiment': 'Error',
        'performance_rating': 'Unable to determine',
        'meeting_minutes': 'Analysis failed',
        'improvement_suggestions': 'Analysis failed',
        'development_plan': 'Analysis failed',
        'technical_score': 0.0,
        'communication_score': 0.0,
        'leadership_score': 0.0,
        'overall_score': '0.0',
      };
    }
  }

  /// Save employee interview result
  Future<void> saveEmployeeInterviewResult(
    String interviewId,
    String videoPath,
    Map<String, dynamic> analysis,
  ) async {
    try {
      await _databaseService.db.update(
        'video_interviews',
        {
          'video_path': videoPath,
          'ai_analysis': analysis.toString(),
          'confidence_score': double.tryParse(analysis['confidence'].replaceAll('%', '')) ?? 0.0,
          'sentiment_score': analysis['sentiment'] == 'Positive' ? 1.0 : analysis['sentiment'] == 'Neutral' ? 0.0 : -1.0,
          'meeting_minutes': analysis['meeting_minutes'],
          'improvement_suggestions': analysis['improvement_suggestions'],
          'status': 'completed',
          'completed_at': DateTime.now().toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [interviewId],
      );

      Logger.info('Employee interview result saved successfully: $interviewId');
    } catch (e) {
      Logger.error('Failed to save employee interview result', e);
      rethrow;
    }
  }

  /// Get HR's interview history
  Future<List<Map<String, dynamic>>> getHRInterviewHistory(String hrId) async {
    try {
      return await _databaseService.db.query(
        'video_interviews',
        where: 'hr_id = ?',
        whereArgs: [hrId],
        orderBy: 'scheduled_at DESC',
      );
    } catch (e) {
      Logger.error('Failed to get HR interview history', e);
      return [];
    }
  }

  /// Get employee interview analytics for HR dashboard
  Future<Map<String, dynamic>> getEmployeeInterviewAnalytics(String hrId) async {
    try {
      final interviews = await _databaseService.db.query(
        'video_interviews',
        where: 'hr_id = ? AND interview_type IS NOT NULL',
        whereArgs: [hrId],
      );

      final totalInterviews = interviews.length;
      final completedInterviews = interviews.where((i) => i['status'] == 'completed').length;
      final scheduledInterviews = interviews.where((i) => i['status'] == 'scheduled').length;
      final inProgressInterviews = interviews.where((i) => i['status'] == 'in_progress').length;

      final averageConfidence = interviews.isEmpty
          ? 0.0
          : interviews.fold(0.0, (sum, i) => sum + (i['confidence_score'] as num? ?? 0)) / interviews.length;

      final interviewTypes = <String, int>{};
      for (final interview in interviews) {
        final type = interview['interview_type'] as String? ?? 'unknown';
        interviewTypes[type] = (interviewTypes[type] ?? 0) + 1;
      }

      return {
        'total_interviews': totalInterviews,
        'completed_interviews': completedInterviews,
        'scheduled_interviews': scheduledInterviews,
        'in_progress_interviews': inProgressInterviews,
        'average_confidence': averageConfidence.toStringAsFixed(1),
        'interview_types_breakdown': interviewTypes,
      };
    } catch (e) {
      Logger.error('Failed to get employee interview analytics', e);
      return {
        'total_interviews': 0,
        'completed_interviews': 0,
        'scheduled_interviews': 0,
        'in_progress_interviews': 0,
        'average_confidence': '0.0',
        'interview_types_breakdown': {},
      };
    }
  }

  // Helper methods for employee interview analysis

  String _rateEmployeePerformance(double confidence, String sentiment) {
    if (confidence >= 85 && sentiment == 'Positive') {
      return 'Outstanding';
    } else if (confidence >= 75 && sentiment != 'Negative') {
      return 'Exceeds Expectations';
    } else if (confidence >= 65) {
      return 'Meets Expectations';
    } else if (confidence >= 55) {
      return 'Below Expectations';
    } else {
      return 'Needs Improvement';
    }
  }

  String _generateMeetingMinutes(String interviewType) {
    final now = DateTime.now();
    final dateStr = '${now.month}/${now.day}/${now.year}';

    switch (interviewType.toLowerCase()) {
      case 'performance_review':
        return '''
Performance Review Meeting Minutes - $dateStr

Attendees:
- HR Representative
- Employee

Discussion Points:
1. Performance highlights from the past quarter
2. Achievement of set goals and objectives
3. Areas of strength and improvement
4. Career development opportunities
5. Goal setting for the next quarter

Key Outcomes:
- Performance rating determined
- Development plan established
- Next review scheduled
        '''.trim();

      case 'promotion_discussion':
        return '''
Promotion Discussion Meeting Minutes - $dateStr

Attendees:
- HR Representative
- Employee

Discussion Points:
1. Current role responsibilities and achievements
2. Promotion criteria and requirements
3. Skills assessment and readiness for new role
4. Career progression plan
5. Compensation and benefits discussion

Key Outcomes:
- Promotion decision communicated
- Transition plan outlined
- Training requirements identified
        '''.trim();

      case 'exit_interview':
        return '''
Exit Interview Meeting Minutes - $dateStr

Attendees:
- HR Representative
- Departing Employee

Discussion Points:
1. Reason for leaving
2. Overall experience with the company
3. Feedback on management and processes
4. Suggestions for improvement
5. Transition and knowledge transfer plan

Key Outcomes:
- Exit feedback documented
- Transition plan established
- Reference and future contact agreement
        '''.trim();

      default:
        return '''
Employee Interview Meeting Minutes - $dateStr

Attendees:
- HR Representative
- Employee

Discussion Points:
1. Current role and responsibilities
2. Performance feedback
3. Development opportunities
4. Goals and objectives
5. Support needed from HR/organization

Key Outcomes:
- Discussion points addressed
- Action items identified
- Follow-up plan established
        '''.trim();
    }
  }

  String _generateImprovementSuggestions(double confidence, String sentiment) {
    final suggestions = <String>[];

    if (confidence < 70) {
      suggestions.add('Communication skills training');
      suggestions.add('Public speaking workshops');
    }

    if (sentiment == 'Negative') {
      suggestions.add('Stress management training');
      suggestions.add('Work-life balance coaching');
    }

    if (_calculateTechnicalScore() < 70) {
      suggestions.add('Technical skills development');
      suggestions.add('Certification programs');
    }

    if (_calculateLeadershipScore() < 70) {
      suggestions.add('Leadership training programs');
      suggestions.add('Mentorship opportunities');
    }

    return suggestions.isNotEmpty ? suggestions.join(', ') : 'Continue current performance level';
  }

  String _generateDevelopmentPlan(String improvementSuggestions) {
    if (improvementSuggestions == 'Continue current performance level') {
      return 'Maintain current development trajectory with regular performance reviews';
    }

    return '''
Development Plan:
1. Short-term goals (3-6 months):
   - Address immediate improvement areas
   - Schedule training sessions

2. Medium-term goals (6-12 months):
   - Build on foundational skills
   - Take on stretch assignments

3. Long-term goals (1-2 years):
   - Prepare for advancement opportunities
   - Develop leadership capabilities

4. Support and Resources:
   - Mentorship program
   - Professional development budget
   - Regular feedback sessions
    '''.trim();
  }

  double _calculateLeadershipScore() {
    return 70.0 + (25.0 * (DateTime.now().millisecond / 1000));
  }
}
