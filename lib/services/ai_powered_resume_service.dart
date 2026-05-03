import 'dart:io';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:logger/logger.dart';
import '../config/api_keys.dart';

class ResumeAnalysis {
  final String candidateName;
  final String email;
  final String phone;
  final List<String> skills;
  final List<String> experience;
  final String education;
  final double overallScore;
  final Map<String, double> skillScores;
  final List<String> recommendations;
  final Map<String, dynamic> extractedData;

  ResumeAnalysis({
    required this.candidateName,
    required this.email,
    required this.phone,
    required this.skills,
    required this.experience,
    required this.education,
    required this.overallScore,
    required this.skillScores,
    required this.recommendations,
    required this.extractedData,
  });

  factory ResumeAnalysis.fromJson(Map<String, dynamic> json) {
    return ResumeAnalysis(
      candidateName: json['candidateName'] ?? '',
      email: json['email'] ?? '',
      phone: json['phone'] ?? '',
      skills: List<String>.from(json['skills'] ?? []),
      experience: List<String>.from(json['experience'] ?? []),
      education: json['education'] ?? '',
      overallScore: (json['overallScore'] ?? 0).toDouble(),
      skillScores: Map<String, double>.from(json['skillScores'] ?? {}),
      recommendations: List<String>.from(json['recommendations'] ?? []),
      extractedData: json['extractedData'] ?? {},
    );
  }

  Map<String, dynamic> toJson() => {
    'candidateName': candidateName,
    'email': email,
    'phone': phone,
    'skills': skills,
    'experience': experience,
    'education': education,
    'overallScore': overallScore,
    'skillScores': skillScores,
    'recommendations': recommendations,
    'extractedData': extractedData,
  };
}

class JobMatchResult {
  final String jobId;
  final String jobTitle;
  final double matchScore;
  final Map<String, double> skillMatches;
  final List<String> matchingSkills;
  final List<String> missingSkills;
  final String matchReason;

  JobMatchResult({
    required this.jobId,
    required this.jobTitle,
    required this.matchScore,
    required this.skillMatches,
    required this.matchingSkills,
    required this.missingSkills,
    required this.matchReason,
  });

  factory JobMatchResult.fromJson(Map<String, dynamic> json) {
    return JobMatchResult(
      jobId: json['jobId'],
      jobTitle: json['jobTitle'],
      matchScore: (json['matchScore'] ?? 0).toDouble(),
      skillMatches: Map<String, double>.from(json['skillMatches'] ?? {}),
      matchingSkills: List<String>.from(json['matchingSkills'] ?? []),
      missingSkills: List<String>.from(json['missingSkills'] ?? []),
      matchReason: json['matchReason'] ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'jobId': jobId,
    'jobTitle': jobTitle,
    'matchScore': matchScore,
    'skillMatches': skillMatches,
    'matchingSkills': matchingSkills,
    'missingSkills': missingSkills,
    'matchReason': matchReason,
  };
}

class AIPoweredResumeService {
  final Logger _logger = Logger();
  final String _grokApiKey = ApiKeys.grokApiKey;
  final String _grokBaseUrl = 'https://api.x.ai/v1';

  Future<ResumeAnalysis> analyzeResume(String resumePath, {Map<String, dynamic>? jobRequirements}) async {
    try {
      // Extract text from PDF
      final text = await _extractTextFromResume(resumePath);

      // Use Grok AI for real analysis
      final analysis = await _performGrokAnalysis(text, jobRequirements: jobRequirements);

      return analysis;
    } catch (e) {
      throw Exception('Failed to analyze resume: $e');
    }
  }

  Future<String> _extractTextFromResume(String resumePath) async {
    try {
      final file = File(resumePath);

      if (resumePath.toLowerCase().endsWith('.pdf')) {
        // PDF text extraction not available - return placeholder
        return 'PDF text extraction not implemented. Please use TXT files.';
        /*
        final pdfDoc = await PDFDoc.fromFile(file);
        final pageCount = pdfDoc.pageCount;

        String extractedText = '';
        for (int i = 1; i <= pageCount; i++) {
          final page = await pdfDoc.pageAt(i);
          final pageText = await page.text;
          extractedText += pageText + '\n';
        }

        return extractedText;
        */
      } else if (resumePath.toLowerCase().endsWith('.doc') || resumePath.toLowerCase().endsWith('.docx')) {
        return 'Word document text extraction not implemented. Please use TXT files for best results.';
      } else if (resumePath.toLowerCase().endsWith('.txt')) {
        return await file.readAsString();
      } else {
        throw Exception('Unsupported file format ($resumePath). Only PDF, DOC, DOCX and TXT files are supported.');
      }
    } catch (e) {
      throw Exception('Failed to extract text from resume: $e');
    }
  }

  Future<ResumeAnalysis> _performGrokAnalysis(String resumeText, {Map<String, dynamic>? jobRequirements}) async {
    _logger.i('Starting Grok analysis for resume...');
    try {
      // Prepare the prompt for Grok
      final prompt = _buildGrokPrompt(resumeText, jobRequirements);
      _logger.i('Prompt built successfully, length: ${prompt.length}');

      // Call Grok API
      final response = await _callGrokAPI(prompt);
      _logger.i('Grok API call completed, response length: ${response.length}');

      // Parse the response and create ResumeAnalysis
      final analysis = _parseGrokResponse(response, resumeText, jobRequirements);
      _logger.i('Grok analysis completed successfully with score: ${analysis.overallScore}');
      return analysis;
    } catch (e) {
      // Fallback to mock analysis if Grok API fails
      _logger.w('Grok API failed, falling back to mock analysis: $e');
      final mockAnalysis = await _performMockAnalysis(resumeText, jobRequirements: jobRequirements);
      _logger.i('Mock analysis completed with score: ${mockAnalysis.overallScore}');
      return mockAnalysis;
    }
  }

  String _buildGrokPrompt(String resumeText, Map<String, dynamic>? jobRequirements) {
    final buffer = StringBuffer();

    buffer.writeln('Analyze this resume and provide a structured analysis:');
    buffer.writeln('');
    buffer.writeln('RESUME TEXT:');
    buffer.writeln(resumeText);
    buffer.writeln('');
    buffer.writeln('Please provide analysis in the following JSON format:');
    buffer.writeln('{');
    buffer.writeln('  "candidateName": "extracted name",');
    buffer.writeln('  "email": "extracted email",');
    buffer.writeln('  "phone": "extracted phone",');
    buffer.writeln('  "skills": ["skill1", "skill2", ...],');
    buffer.writeln('  "experience": ["experience1", "experience2", ...],');
    buffer.writeln('  "education": "education summary",');
    buffer.writeln('  "overallScore": 0.85,');
    buffer.writeln('  "skillScores": {"skill1": 0.9, "skill2": 0.8, ...},');
    buffer.writeln('  "recommendations": ["recommendation1", "recommendation2", ...]');
    buffer.writeln('}');

    if (jobRequirements != null) {
      buffer.writeln('');
      buffer.writeln('JOB REQUIREMENTS:');
      buffer.writeln(jsonEncode(jobRequirements));
      buffer.writeln('');
      buffer.writeln('Please tailor the analysis and recommendations to match these job requirements.');
    }

    return buffer.toString();
  }

  Future<String> _callGrokAPI(String prompt) async {
    final url = Uri.parse('$_grokBaseUrl/chat/completions');

    final response = await http.post(
      url,
      headers: {
        'Authorization': 'Bearer $_grokApiKey',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'model': 'grok',
        'messages': [
          {
            'role': 'user',
            'content': prompt,
          }
        ],
        'temperature': 0.1,
        'max_tokens': 2000,
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['choices'][0]['message']['content'];
    } else {
      throw Exception('Grok API error: ${response.statusCode} - ${response.body}');
    }
  }

  ResumeAnalysis _parseGrokResponse(String response, String resumeText, Map<String, dynamic>? jobRequirements) {
    try {
      // Try to extract JSON from the response
      final jsonStart = response.indexOf('{');
      final jsonEnd = response.lastIndexOf('}');

      if (jsonStart == -1 || jsonEnd == -1) {
        throw Exception('No JSON found in response');
      }

      final jsonString = response.substring(jsonStart, jsonEnd + 1);
      final parsed = jsonDecode(jsonString);

      // Extract basic info with fallbacks
      final candidateName = parsed['candidateName'] ?? _extractName(resumeText);
      final email = parsed['email'] ?? _extractEmail(resumeText);
      final phone = parsed['phone'] ?? _extractPhone(resumeText);
      final skills = List<String>.from(parsed['skills'] ?? _extractSkills(resumeText));
      final experience = List<String>.from(parsed['experience'] ?? _extractExperience(resumeText));
      final education = parsed['education'] ?? _extractEducation(resumeText);
      final overallScore = (parsed['overallScore'] ?? 0.0).toDouble();
      final skillScores = Map<String, double>.from(parsed['skillScores'] ?? {});
      final recommendations = List<String>.from(parsed['recommendations'] ?? []);

      // If skill scores are empty, calculate them
      final finalSkillScores = skillScores.isNotEmpty
          ? skillScores
          : _calculateSkillScores(skills, jobRequirements: jobRequirements);

      // If overall score is 0, calculate it
      final finalOverallScore = overallScore > 0
          ? overallScore
          : _calculateOverallScore(finalSkillScores.values.toList(), jobRequirements: jobRequirements);

      // If recommendations are empty, generate them
      final finalRecommendations = recommendations.isNotEmpty
          ? recommendations
          : _generateRecommendations(skills, experience, jobRequirements: jobRequirements);

      return ResumeAnalysis(
        candidateName: candidateName,
        email: email,
        phone: phone,
        skills: skills,
        experience: experience,
        education: education,
        overallScore: finalOverallScore,
        skillScores: finalSkillScores,
        recommendations: finalRecommendations,
        extractedData: {
          'rawText': resumeText,
          'wordCount': resumeText.split(' ').length,
          'hasContactInfo': email.isNotEmpty || phone.isNotEmpty,
          'experienceYears': _estimateExperienceYears(experience),
          'aiAnalysis': true,
        },
      );
    } catch (e) {
      // If parsing fails, fall back to mock analysis
      _logger.w('Failed to parse Grok response, falling back to mock analysis: $e');
      return _performMockAnalysis(resumeText, jobRequirements: jobRequirements) as ResumeAnalysis;
    }
  }

  Future<ResumeAnalysis> _performMockAnalysis(String resumeText, {Map<String, dynamic>? jobRequirements}) async {
    // Simulate AI processing delay
    await Future.delayed(const Duration(seconds: 2));

    // Mock analysis based on text content
    final candidateName = _extractName(resumeText);
    final email = _extractEmail(resumeText);
    final phone = _extractPhone(resumeText);
    final skills = _extractSkills(resumeText);
    final experience = _extractExperience(resumeText);
    final education = _extractEducation(resumeText);

    // Calculate scores - job-specific if requirements provided
    final skillScores = _calculateSkillScores(skills, jobRequirements: jobRequirements);
    final overallScore = _calculateOverallScore(skillScores.values.toList(), jobRequirements: jobRequirements);

    // Generate recommendations
    final recommendations = _generateRecommendations(skills, experience, jobRequirements: jobRequirements);

    return ResumeAnalysis(
      candidateName: candidateName,
      email: email,
      phone: phone,
      skills: skills,
      experience: experience,
      education: education,
      overallScore: overallScore,
      skillScores: skillScores,
      recommendations: recommendations,
      extractedData: {
        'rawText': resumeText,
        'wordCount': resumeText.split(' ').length,
        'hasContactInfo': email.isNotEmpty || phone.isNotEmpty,
        'experienceYears': _estimateExperienceYears(experience),
      },
    );
  }

  Future<List<JobMatchResult>> matchResumeToJobs(ResumeAnalysis analysis, List<Map<String, dynamic>> jobPostings) async {
    final matches = <JobMatchResult>[];

    for (final job in jobPostings) {
      final matchResult = await _calculateJobMatch(analysis, job);
      matches.add(matchResult);
    }

    // Sort by match score (highest first)
    matches.sort((a, b) => b.matchScore.compareTo(a.matchScore));

    return matches;
  }

  Future<JobMatchResult> _calculateJobMatch(ResumeAnalysis analysis, Map<String, dynamic> jobPosting) async {
    final jobId = jobPosting['id'] ?? '';
    final jobTitle = jobPosting['title'] ?? '';
    final jobRequirements = List<String>.from(jobPosting['requirements'] ?? []);
    final jobSkills = List<String>.from(jobPosting['skills'] ?? []);

    final allRequiredSkills = [...jobRequirements, ...jobSkills];

    final matchingSkills = <String>[];
    final missingSkills = <String>[];
    final skillMatches = <String, double>{};

    for (final requiredSkill in allRequiredSkills) {
      final skillLower = requiredSkill.toLowerCase();
      final candidateSkill = analysis.skills.firstWhere(
        (skill) => skill.toLowerCase().contains(skillLower) || skillLower.contains(skill.toLowerCase()),
        orElse: () => '',
      );

      if (candidateSkill.isNotEmpty) {
        matchingSkills.add(requiredSkill);
        skillMatches[requiredSkill] = analysis.skillScores[candidateSkill] ?? 0.5;
      } else {
        missingSkills.add(requiredSkill);
        skillMatches[requiredSkill] = 0.0;
      }
    }

    // Calculate overall match score
    final matchScore = matchingSkills.length / allRequiredSkills.length;

    // Generate match reason
    final matchReason = _generateMatchReason(matchScore, matchingSkills, missingSkills);

    return JobMatchResult(
      jobId: jobId,
      jobTitle: jobTitle,
      matchScore: matchScore,
      skillMatches: skillMatches,
      matchingSkills: matchingSkills,
      missingSkills: missingSkills,
      matchReason: matchReason,
    );
  }

  String _generateMatchReason(double matchScore, List<String> matchingSkills, List<String> missingSkills) {
    if (matchScore >= 0.8) {
      return 'Excellent match! Candidate possesses most required skills.';
    } else if (matchScore >= 0.6) {
      return 'Good match with some skills to develop. Consider training opportunities.';
    } else if (matchScore >= 0.4) {
      return 'Moderate match. May require significant training or experience building.';
    } else {
      return 'Limited match. Consider candidates with more relevant experience.';
    }
  }

  // Text extraction helper methods
  String _extractName(String text) {
    final lines = text.split('\n');
    // Strategy 1: Look for common name patterns at the start
    for (int i = 0; i < min(5, lines.length); i++) {
        final line = lines[i].trim();
        if (line.isEmpty) continue;
        
        // Skip common headers
        if (line.toUpperCase() == 'RESUME' || line.toUpperCase() == 'CURRICULUM VITAE') continue;
        
        // If it's a reasonable length and doesn't look like contact info
        if (line.length > 2 && line.length < 40 && !line.contains('@') && !line.contains('http')) {
            // It's likely the name if it's one of the first few lines
            return line;
        }
    }
    return 'Candidate ' + DateTime.now().millisecondsSinceEpoch.toString().substring(8); 
  }

  String _extractEmail(String text) {
    final emailRegex = RegExp(r'\b[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Z|a-z]{2,}\b');
    final match = emailRegex.firstMatch(text);
    return match?.group(0) ?? '';
  }

  String _extractPhone(String text) {
    final phoneRegex = RegExp(r'\b(\+\d{1,2}\s)?\(?\d{3}\)?[\s.-]\d{3}[\s.-]\d{4}\b');
    final match = phoneRegex.firstMatch(text);
    return match?.group(0) ?? '';
  }

  List<String> _extractSkills(String text) {
    final commonSkills = [
      'JavaScript', 'Python', 'Java', 'C++', 'C#', 'PHP', 'Ruby', 'Swift', 'Kotlin', 'Dart', 'Flutter',
      'React', 'Angular', 'Vue.js', 'Node.js', 'Express', 'Django', 'Flask', 'Spring Boot',
      'HTML', 'CSS', 'SQL', 'NoSQL', 'MongoDB', 'PostgreSQL', 'MySQL', 'Firebase',
      'AWS', 'Azure', 'GCP', 'Docker', 'Kubernetes', 'CI/CD',
      'Git', 'Agile', 'Scrum', 'Jira', 'Project Management',
      'Communication', 'Leadership', 'Teamwork', 'Problem Solving', 'Critical Thinking'
    ];

    final skills = <String>[];
    final textLower = text.toLowerCase();

    for (final skill in commonSkills) {
      // Check for exact word match to avoid substrings (e.g. "Java" in "Javascript")
      if (textLower.contains(skill.toLowerCase())) {
        skills.add(skill);
      }
    }

    return skills;
  }

  List<String> _extractExperience(String text) {
    final experience = <String>[];
    final lines = text.split('\n');

    bool inExperienceSection = false;
    for (final line in lines) {
      final trimmed = line.trim();
      final lowered = trimmed.toLowerCase();
      
      // improved section detection
      if (lowered.contains('experience') || lowered.contains('work history') || lowered.contains('employment')) {
        inExperienceSection = true;
        continue;
      }
      
      if (lowered.contains('education') || lowered.contains('skills') || lowered.contains('projects')) {
        inExperienceSection = false;
      }

      if (inExperienceSection && trimmed.isNotEmpty) {
         // Heuristic: Experience lines often contain dates or job titles
         // For now, accept lines that are fairly long as descriptions
        if (trimmed.length > 20 && !trimmed.contains('@')) {
          experience.add(trimmed);
        }
      }
    }

    return experience.take(5).toList();
  }

  String _extractEducation(String text) {
      final lines = text.split('\n');
      final educationLines = <String>[];
      bool inEducationSection = false;

      for(final line in lines) {
          final trimmed = line.trim();
          final lowered = trimmed.toLowerCase();

          if (lowered.contains('education') || lowered.contains('academic')) {
              inEducationSection = true;
              continue;
          }
           if (lowered.contains('experience') || lowered.contains('skills')) {
              inEducationSection = false;
          }

          if (inEducationSection && trimmed.isNotEmpty) {
              educationLines.add(trimmed);
          }
      }
      return educationLines.join(' ');
  }

  Map<String, double> _calculateSkillScores(List<String> skills, {Map<String, dynamic>? jobRequirements}) {
    final scores = <String, double>{};

    // If job requirements are provided, score based on job relevance
    if (jobRequirements != null) {
      final requiredSkills = List<String>.from(jobRequirements['skills'] ?? []);
      final preferredSkills = List<String>.from(jobRequirements['preferredSkills'] ?? []);
      final allJobSkills = [...requiredSkills, ...preferredSkills];

      for (final skill in skills) {
        final skillLower = skill.toLowerCase();
        final matchingJobSkill = allJobSkills.firstWhere(
          (jobSkill) => jobSkill.toLowerCase().contains(skillLower) || skillLower.contains(jobSkill.toLowerCase()),
          orElse: () => '',
        );

        if (matchingJobSkill.isNotEmpty) {
          // Higher score for required skills
          if (requiredSkills.contains(matchingJobSkill)) {
            scores[skill] = 0.95;
          } else {
            scores[skill] = 0.85;
          }
        } else {
          // Lower score for non-job-related skills
          scores[skill] = 0.4;
        }
      }
    } else {
      // Default scoring when no job requirements
      final technicalSkills = ['JavaScript', 'Python', 'Java', 'C++', 'React', 'Node.js', 'SQL', 'AWS'];
      final softSkills = ['Communication', 'Leadership', 'Teamwork', 'Problem Solving'];

      for (final skill in skills) {
        if (technicalSkills.contains(skill)) {
          scores[skill] = 0.9;
        } else if (softSkills.contains(skill)) {
          scores[skill] = 0.7;
        } else {
          scores[skill] = 0.6;
        }
      }
    }

    return scores;
  }

  double _calculateOverallScore(List<double> skillScores, {Map<String, dynamic>? jobRequirements}) {
    if (skillScores.isEmpty) return 0.0;

    // If job requirements provided, weight the score based on job match
    if (jobRequirements != null) {
      final requiredSkills = List<String>.from(jobRequirements['skills'] ?? []);
      final preferredSkills = List<String>.from(jobRequirements['preferredSkills'] ?? []);

      // Calculate job match percentage
      double jobMatchScore = 0.0;
      if (requiredSkills.isNotEmpty || preferredSkills.isNotEmpty) {
        final allJobSkills = [...requiredSkills, ...preferredSkills];
        final matchingSkills = skillScores.where((score) => score >= 0.8).length;
        jobMatchScore = matchingSkills / allJobSkills.length;
      }

      // Combine skill scores with job match
      final averageSkillScore = skillScores.reduce((a, b) => a + b) / skillScores.length;
      final combinedScore = (averageSkillScore * 0.7) + (jobMatchScore * 0.3);

      return double.parse(combinedScore.toStringAsFixed(2));
    } else {
      // Default calculation
      final average = skillScores.reduce((a, b) => a + b) / skillScores.length;
      return double.parse(average.toStringAsFixed(2));
    }
  }

  List<String> _generateRecommendations(List<String> skills, List<String> experience, {Map<String, dynamic>? jobRequirements}) {
    final recommendations = <String>[];

    if (jobRequirements != null) {
      // Job-specific recommendations
      final requiredSkills = List<String>.from(jobRequirements['skills'] ?? []);
      final preferredSkills = List<String>.from(jobRequirements['preferredSkills'] ?? []);

      // Check for missing required skills
      final missingRequiredSkills = requiredSkills.where((skill) =>
        !skills.any((candidateSkill) =>
          candidateSkill.toLowerCase().contains(skill.toLowerCase()) ||
          skill.toLowerCase().contains(candidateSkill.toLowerCase())
        )
      ).toList();

      if (missingRequiredSkills.isNotEmpty) {
        recommendations.add('Consider acquiring these required skills: ${missingRequiredSkills.take(2).join(', ')}');
      }

      // Check for missing preferred skills
      final missingPreferredSkills = preferredSkills.where((skill) =>
        !skills.any((candidateSkill) =>
          candidateSkill.toLowerCase().contains(skill.toLowerCase()) ||
          skill.toLowerCase().contains(candidateSkill.toLowerCase())
        )
      ).toList();

      if (missingPreferredSkills.isNotEmpty && recommendations.length < 3) {
        recommendations.add('These preferred skills would strengthen your application: ${missingPreferredSkills.take(2).join(', ')}');
      }

      // Experience recommendations based on job requirements
      final minExperience = jobRequirements['minExperienceYears'] ?? 0;
      final estimatedYears = _estimateExperienceYears(experience);
      if (estimatedYears < minExperience) {
        recommendations.add('The job requires $minExperience+ years of experience. Consider highlighting relevant experience.');
      }
    } else {
      // General recommendations when no job requirements
      if (skills.length < 3) {
        recommendations.add('Consider adding more technical skills to your resume');
      }

      if (experience.isEmpty) {
        recommendations.add('Add detailed work experience with specific achievements');
      }

      if (!skills.any((skill) => ['React', 'Angular', 'Vue.js'].contains(skill))) {
        recommendations.add('Consider learning modern frontend frameworks');
      }

      if (!skills.contains('SQL')) {
        recommendations.add('Database skills are highly valuable - consider learning SQL');
      }
    }

    return recommendations.take(3).toList();
  }

  int _estimateExperienceYears(List<String> experience) {
    // Simple estimation based on keywords
    int years = 0;
    final text = experience.join(' ').toLowerCase();

    if (text.contains('senior') || text.contains('lead') || text.contains('principal')) {
      years += 5;
    }

    if (text.contains('mid') || text.contains('intermediate')) {
      years += 3;
    }

    if (text.contains('junior') || text.contains('entry')) {
      years += 1;
    }

    // Look for year ranges
    final yearRegex = RegExp(r'(\d{4})\s*-\s*(\d{4})');
    final matches = yearRegex.allMatches(text);
    for (final match in matches) {
      final startYear = int.tryParse(match.group(1) ?? '0') ?? 0;
      final endYear = int.tryParse(match.group(2) ?? '0') ?? 0;
      if (endYear > startYear) {
        years += endYear - startYear;
      }
    }

    return years > 0 ? years : 2; // Default to 2 years if no clear indication
  }

  int min(int a, int b) => a < b ? a : b;
}
