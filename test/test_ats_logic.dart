// ignore_for_file: avoid_print
import 'package:hr360/services/ats_scoring_engine.dart';

void main() {
  print('--------------------------------------------------');
  print('ROLE-AWARE ATS SCORING ENGINE - VERIFICATION TEST');
  print('--------------------------------------------------\n');

  // 1. Define a Mock Resume (Flutter Developer context)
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
    - Mentored junior developers and led code reviews.
    
    Mobile Developer | Startup Inc
    2018 - 2020 (2 years)
    - Built Android apps using Java and Kotlin.
    - Integrated third-party APIs and Payment Gateways.
    
    EDUCATION
    B.Tech Computer Science | University of Tech
  ''';

  // 2. Scenario A: Correct Role Match (JobRole.flutterDeveloper)
  print('TEST CASE 1: Matching "Flutter Developer" Resume to "Flutter Developer" Role');
  
  final startA = DateTime.now();
  final resultA = ATSScoringEngine.calculateScore(flutterResume, JobRole.flutterDeveloper);
  final endA = DateTime.now();
  
  printResult(resultA);
  print('Calculation Time: ${endA.difference(startA).inMilliseconds}ms\n');

  // 3. Scenario B: Incorrect Role Match (JobRole.hrExecutive)
  // Same resume, but applying for HR role. Score should be significantly lower.
  print('--------------------------------------------------');
  print('TEST CASE 2: Matching "Flutter Developer" Resume to "HR Executive" Role');
  print('(Testing Role Sensitivity: Score should drastically drop)');
  
  final resultB = ATSScoringEngine.calculateScore(flutterResume, JobRole.hrExecutive);
  printResult(resultB);
  
  // 4. Validation
  print('--------------------------------------------------');
  print('FINAL VERIFICATION RESULTS:');
  bool isDynamic = resultA.overallScore != resultB.overallScore;
  bool isRoleSpecific = resultA.overallScore > resultB.overallScore;
  
  print('Dynamic Scoring Check: ${isDynamic ? "PASS" : "FAIL"} (Scores differ)');
  print('Role Sensitivity Check: ${isRoleSpecific ? "PASS" : "FAIL"} (Flutter score > HR score)');
  
  if (isDynamic && isRoleSpecific) {
    print('\n✅ SUCCESS: ATS Engine is correctly adapting score based on Job Role.');
  } else {
    print('\n❌ FAILURE: ATS Engine is not role-sensitive enough.');
  }
}

void printResult(ATSScoreBreakdown result) {
  print('Overall ATS Score: ${result.overallScore} / 100');
  print('Breakdown:');
  print('  - Keywords Match (40%): ${result.keywordMatchScore}');
  print('  - Skills Relevance (25%): ${result.skillsRelevanceScore}');
  print('  - Experience Rel. (15%): ${result.experienceRelevanceScore}');
  print('  - Structure (10%): ${result.structureScore}');
  print('  - Action Verbs (10%): ${result.actionVerbsScore}');
  
  print('Matched Keywords: ${result.matchedKeywords.join(', ')}');
  print('Missing Keywords (Top 5): ${result.missingKeywords.take(5).join(', ')}');
}
