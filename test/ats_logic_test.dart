import 'package:flutter_test/flutter_test.dart';
import 'package:hr360/services/ats_scoring_engine.dart';

void main() {
  group('ATS Scoring Engine Tests', () {
    
    final String flutterResume = '''
      John Doe
      john.doe@example.com
      123-456-7890
      
      PROFESSIONAL SUMMARY
      Senior Mobile Developer with 5 years of experience building high-performance apps.
      Specialized in Flutter and Dart. Strong background in iOS and Android native development.
      Spearheaded the migration of legacy apps to Flutter 3.0.
      
      SKILLS
      - Technical: Flutter, Dart, Bloc, Provider, Firebase, REST API, SQL, MVVM
      - Tools: Git, VS Code, Android Studio, Jira
      - Soft Skills: Leadership, Problem Solving, Teamwork, Communication
      
      EXPERIENCE
      Senior Flutter Developer | Tech Corp
      2020 - Present (4 years)
      - Developed scalable cross-platform applications using Flutter and Dart.
      - Implemented State Management using Bloc and Riverpod.
      - Optimized app performance, reducing startup time by 30%.
      
      EDUCATION
      B.Tech Computer Science | University of Tech
    ''';

    test('Score should be higher for Correct Role (Flutter) than Incorrect Role (HR)', () {
      final flutterScore = ATSScoringEngine.calculateScore(flutterResume, JobRole.flutterDeveloper);
      final hrScore = ATSScoringEngine.calculateScore(flutterResume, JobRole.hrExecutive);

      // print('Flutter Role Score: ${flutterScore.overallScore}');
      // print('HR Role Score: ${hrScore.overallScore}');

      expect(flutterScore.overallScore, greaterThan(hrScore.overallScore));
      // Expect a significant difference
      expect(flutterScore.overallScore - hrScore.overallScore, greaterThan(20));
    });

    test('Score should be capped at 100', () {
      final perfectResume = '$flutterResume ${RoleKeywordBank.data[JobRole.flutterDeveloper]!['technical']!.join(' ')}'; 
      final result = ATSScoringEngine.calculateScore(perfectResume, JobRole.flutterDeveloper);
      expect(result.overallScore, lessThanOrEqualTo(100));
    });

    test('Detailed breakdown should sum up correctly (approx)', () {
      final result = ATSScoringEngine.calculateScore(flutterResume, JobRole.flutterDeveloper);
      
      // Re-calculate sum manually to verify breakdown consistency
      // Note: The engine logic does some min() capping per component, but the final sum 
      // is weighted. 
      // Formula: (key * 0.4) + (skill * 0.25) + (exp * 0.15) + (struct * 0.1) + (verbs * 0.1)
      
      double calcSum = (result.keywordMatchScore * 0.4) + 
                       (result.skillsRelevanceScore * 0.25) +
                       (result.experienceRelevanceScore * 0.15) +
                       (result.structureScore * 0.10) +
                       (result.actionVerbsScore * 0.10);
      
      // Allow small floating point error
      expect(result.overallScore, closeTo(calcSum, 1.0));
    });
    
    test('Should detect structure elements', () {
       final result = ATSScoringEngine.calculateScore(flutterResume, JobRole.flutterDeveloper);
       expect(result.structureScore, greaterThan(50)); // Should find headers, email, phone
    });

    test('Should identify matching keywords', () {
      final result = ATSScoringEngine.calculateScore(flutterResume, JobRole.flutterDeveloper);
      expect(result.matchedKeywords, contains('flutter'));
      expect(result.matchedKeywords, contains('dart'));
      expect(result.matchedKeywords, contains('bloc'));
    });
  });
}
