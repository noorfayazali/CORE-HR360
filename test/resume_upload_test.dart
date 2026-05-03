import 'package:flutter_test/flutter_test.dart';
import 'package:hr360/services/ai_resume_service.dart';

void main() {
  group('AIResumeService Resume Upload Tests', () {
    late AIResumeService resumeService;

    setUp(() {
      resumeService = AIResumeService();
    });

    test('Service initializes successfully', () async {
      // Test that the service can be initialized without throwing exceptions
      await resumeService.initialize();
      expect(true, true); // If no exception thrown, test passes
    });

    test('Screen resumes returns results with expected structure', () async {
      // Test with mock candidate data
      final mockCandidates = [
        {
          'id': '1',
          'name': 'Test Candidate',
          'email': 'test@example.com',
          'experience': 3,
          'skills': ['Flutter', 'Dart'],
          'education': 'Bachelor of CS',
          'summary': 'Test summary',
          'desired_position': 'Developer'
        }
      ];

      final results = await resumeService.screenResumes(mockCandidates);

      expect(results, isNotEmpty);
      expect(results.length, equals(mockCandidates.length));

      // Check that screening results contain expected fields
      final firstResult = results.first;
      expect(firstResult.containsKey('ai_score'), true);
      expect(firstResult.containsKey('screening_result'), true);
      expect(firstResult.containsKey('recommendations'), true);
      expect(firstResult.containsKey('skill_scores'), true);
    });

    test('Get screening analytics returns proper data structure', () async {
      final analytics = await resumeService.getScreeningAnalytics();

      expect(analytics, isNotNull);
      expect(analytics, isA<Map<String, dynamic>>());
      expect(analytics.containsKey('total_screened'), true);
      expect(analytics.containsKey('passed'), true);
      expect(analytics.containsKey('failed'), true);
      expect(analytics.containsKey('average_score'), true);

      // Verify data types
      expect(analytics['total_screened'], isA<int>());
      expect(analytics['passed'], isA<int>());
      expect(analytics['failed'], isA<int>());
      expect(analytics['average_score'], isA<double>());
    });

    test('Screen resumes handles empty candidate list', () async {
      final results = await resumeService.screenResumes([]);

      expect(results, isEmpty);
      expect(results, equals([]));
    });

    // Note: uploadAndAnalyzeResume() cannot be unit tested easily because it requires
    // actual file picker interaction and file system access. This would need integration
    // testing or widget testing with mocked file picker. The method is tested indirectly
    // through the UI functionality.
  });
}
