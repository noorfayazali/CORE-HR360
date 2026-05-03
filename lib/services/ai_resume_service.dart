import 'package:hr360/services/ai_powered_resume_service.dart';
import 'package:file_picker/file_picker.dart';

class AIResumeService {
  final AIPoweredResumeService _aiService = AIPoweredResumeService();

  Future<void> initialize() async {
    // Initialize AI service if needed
    return Future.value();
  }

  Future<List<Map<String, dynamic>>> screenResumes(
    List<Map<String, dynamic>> candidates, {
    Map<String, dynamic>? jobRequirements,
  }) async {
    final results = <Map<String, dynamic>>[];

    for (final candidate in candidates) {
      try {
        // Create a mock resume text from candidate data
        final resumeText = _createMockResumeText(candidate);

        // Analyze the resume with job requirements
        final analysis = await _aiService.analyzeResume(resumeText, jobRequirements: jobRequirements);

        // Add screening results
        final screenedCandidate = Map<String, dynamic>.from(candidate);
        screenedCandidate['ai_score'] = analysis.overallScore;
        screenedCandidate['screening_result'] = analysis.overallScore >= 0.7 ? 'Passed' : 'Failed';
        screenedCandidate['recommendations'] = analysis.recommendations;
        screenedCandidate['skill_scores'] = analysis.skillScores;

        results.add(screenedCandidate);
      } catch (e) {
        // If analysis fails, add candidate with default values
        final screenedCandidate = Map<String, dynamic>.from(candidate);
        screenedCandidate['ai_score'] = 0.5;
        screenedCandidate['screening_result'] = 'Pending';
        screenedCandidate['recommendations'] = ['Resume analysis failed'];
        screenedCandidate['skill_scores'] = {};

        results.add(screenedCandidate);
      }
    }

    return results;
  }

  Future<Map<String, dynamic>> getScreeningAnalytics() async {
    // Mock analytics data
    return {
      'total_screened': 0,
      'passed': 0,
      'failed': 0,
      'average_score': 0.0,
    };
  }

  Future<Map<String, dynamic>> uploadAndAnalyzeResume() async {
    try {
      // Pick a file
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'doc', 'docx', 'txt'],
        allowMultiple: false,
      );

      if (result == null || result.files.isEmpty) {
        throw Exception('No file selected');
      }

      final file = result.files.first;
      final filePath = file.path;

      if (filePath == null) {
        throw Exception('Invalid file path');
      }

      // Validate file size (max 10MB)
      if (file.size > 10 * 1024 * 1024) {
        throw Exception('File size too large. Maximum size is 10MB.');
      }

      // Analyze the resume
      final analysis = await _aiService.analyzeResume(filePath);

      // Create candidate data from analysis
      final candidate = {
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'name': analysis.candidateName,
        'email': analysis.email,
        'phone': analysis.phone,
        'experience': analysis.extractedData['experienceYears'] ?? 0,
        'skills': analysis.skills,
        'education': analysis.education,
        'summary': analysis.experience.isNotEmpty ? analysis.experience.first : 'Resume uploaded and analyzed',
        'desired_position': 'To be determined',
        'ai_score': analysis.overallScore,
        'screening_result': analysis.overallScore >= 0.7 ? 'Passed' : 'Failed',
        'recommendations': analysis.recommendations,
        'skill_scores': analysis.skillScores,
        'file_name': file.name,
        'file_path': filePath,
        'upload_date': DateTime.now().toIso8601String(),
      };

      return candidate;
    } catch (e) {
      throw Exception('Failed to upload and analyze resume: $e');
    }
  }

  String _createMockResumeText(Map<String, dynamic> candidate) {
    final name = candidate['name'] ?? 'Unknown';
    final email = candidate['email'] ?? '';
    final experience = candidate['experience'] ?? 0;
    final skills = List<String>.from(candidate['skills'] ?? []);
    final education = candidate['education'] ?? '';
    final summary = candidate['summary'] ?? '';

    return '''
$name
$email

PROFESSIONAL SUMMARY
$summary

EXPERIENCE
$experience years of experience

SKILLS
${skills.join(', ')}

EDUCATION
$education
''';
  }
}
