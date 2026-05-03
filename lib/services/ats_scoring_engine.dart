import 'dart:math';

/// Enum defining supported job roles for the ATS
enum JobRole {
  flutterDeveloper,
  javaDeveloper,
  dataAnalyst,
  hrExecutive,
  productManager,
  uxDesigner,
  devOpsEngineer,
  general, // Fallback
}

/// Helper to convert string to JobRole
JobRole getRoleFromString(String role) {
  switch (role.toLowerCase()) {
    case 'flutter developer':
    case 'flutter engineer':
      return JobRole.flutterDeveloper;
    case 'java developer':
    case 'backend engineer':
      return JobRole.javaDeveloper;
    case 'data analyst':
    case 'data scientist':
      return JobRole.dataAnalyst;
    case 'hr executive':
    case 'hr manager':
      return JobRole.hrExecutive;
    case 'product manager':
      return JobRole.productManager;
    case 'ux designer':
      return JobRole.uxDesigner;
    case 'devops engineer':
      return JobRole.devOpsEngineer;
    default:
      return JobRole.general;
  }
}

/// Static bank of keywords per role
class RoleKeywordBank {
  static const Map<JobRole, Map<String, List<String>>> data = {
    JobRole.flutterDeveloper: {
      'technical': [
        'flutter', 'dart', 'bloc', 'provider', 'riverpod', 'getx', 
        'firebase', 'rest api', 'widgets', 'platform channels', 
        'ios', 'android', 'material design', 'cupertino', 'sqflite'
      ],
      'soft': ['problem solving', 'teamwork', 'communication', 'adaptability'],
    },
    JobRole.javaDeveloper: {
      'technical': [
        'java', 'spring boot', 'hibernate', 'microservices', 'rest api',
        'sql', 'mysql', 'postgresql', 'maven', 'gradle', 'kafka',
        'docker', 'kubernetes', 'aws', 'junit'
      ],
      'soft': ['analytical skills', 'debugging', 'mentoring', 'collaboration'],
    },
    JobRole.dataAnalyst: {
      'technical': [
        'python', 'sql', 'tableau', 'power bi', 'excel', 'pandas',
        'numpy', 'matplotlib', 'statistics', 'data visualization',
        'r', 'sas', 'etl', 'bigquery', 'data cleaning'
      ],
      'soft': ['critical thinking', 'presentation', 'storytelling', 'attention to detail'],
    },
    JobRole.hrExecutive: {
      'technical': [
        'recruitment', 'employee relations', 'compliance', 'sourcing',
        'ats', 'labor laws', 'payroll', 'benefits', 'onboarding',
        'performance management', 'screening', 'interviewing'
      ],
      'soft': ['empathy', 'negotiation', 'confidentiality', 'organization'],
    },
    JobRole.productManager: {
      'technical': [
        'agile', 'scrum', 'roadmap', 'user stories', 'jira', 'confluence',
        'market research', 'analytics', 'ab testing', 'strategy'
      ],
      'soft': ['leadership', 'vision', 'stakeholder management', 'prioritization'],
    },
    JobRole.uxDesigner: {
      'technical': [
        'figma', 'sketch', 'adobe xd', 'prototyping', 'wireframing',
        'user research', 'usability testing', 'interaction design',
        'information architecture', 'components'
      ],
      'soft': ['empathy', 'creativity', 'feedback', 'user-centric'],
    },
    JobRole.devOpsEngineer: {
      'technical': [
        'aws', 'azure', 'docker', 'kubernetes', 'jenkins', 'ci/cd',
        'terraform', 'ansible', 'linux', 'bash', 'scripting', 'monitoring'
      ],
      'soft': ['automation mindset', 'incident response', 'collaboration'],
    },
    JobRole.general: {
      // Fallback set
      'technical': ['computer', 'office', 'internet'],
      'soft': ['communication', 'hard working'],
    }
  };

  /// Common action verbs that boost score
  static const List<String> actionVerbs = [
    'developed', 'managed', 'led', 'created', 'designed', 'implemented',
    'optimized', 'achieved', 'improved', 'increased', 'reduced',
    'launched', 'coordinated', 'analyzed', 'built', 'spearheaded'
  ];
}

/// Detailed breakdown of the ATS Score
class ATSScoreBreakdown {
  final double overallScore; // 0-100
  final double keywordMatchScore; // 0-100 (Weight: 40%)
  final double skillsRelevanceScore; // 0-100 (Weight: 25%)
  final double experienceRelevanceScore; // 0-100 (Weight: 15%)
  final double structureScore; // 0-100 (Weight: 10%)
  final double actionVerbsScore; // 0-100 (Weight: 10%)
  
  final List<String> matchedKeywords;
  final List<String> missingKeywords;

  ATSScoreBreakdown({
    required this.overallScore,
    required this.keywordMatchScore,
    required this.skillsRelevanceScore,
    required this.experienceRelevanceScore,
    required this.structureScore,
    required this.actionVerbsScore,
    this.matchedKeywords = const [],
    this.missingKeywords = const [],
  });

  Map<String, dynamic> toJson() => {
    'overallScore': overallScore,
    'breakdown': {
      'keywordMatch': keywordMatchScore,
      'skillsRelevance': skillsRelevanceScore,
      'experienceRelevance': experienceRelevanceScore,
      'structure': structureScore,
      'actionVerbs': actionVerbsScore,
    },
    'matchedKeywords': matchedKeywords,
    'missingKeywords': missingKeywords.take(10).toList(), // Limit output
  };
}

/// The Core Scoring Engine
class ATSScoringEngine {
  
  /// Main method to calculate score
  static ATSScoreBreakdown calculateScore(String resumeText, JobRole targetRole) {
    // 1. Preprocessing
    final String normalizedText = resumeText.toLowerCase();
    
    // 2. Fetch Role Data
    final roleKeywords = RoleKeywordBank.data[targetRole] ?? RoleKeywordBank.data[JobRole.general]!;
    final List<String> technicalKeywords = roleKeywords['technical']!;
    final List<String> softSkills = roleKeywords['soft']!;
    final List<String> allTargetKeywords = [...technicalKeywords, ...softSkills];

    // 3. Component 1: Role-Based Keyword Match (40%)
    // How many of the specified role keywords are present?
    final List<String> foundKeywords = [];
    final List<String> missingKeywords = [];
    
    for (var keyword in allTargetKeywords) {
      if (normalizedText.contains(keyword.toLowerCase())) {
        foundKeywords.add(keyword);
      } else {
        missingKeywords.add(keyword);
      }
    }
    
    double keywordMatchRaw = 0.0;
    if (allTargetKeywords.isNotEmpty) {
      keywordMatchRaw = (foundKeywords.length / allTargetKeywords.length) * 100;
    }
    // Cap raw match at 100, though math implies it won't exceed.
    // Boost slightly if key Technical skills are found (first 5 in list usually most critical)
    if (foundKeywords.length > allTargetKeywords.length / 2) {
      keywordMatchRaw = min(100, keywordMatchRaw * 1.1); 
    }

    // 4. Component 2: Skills Relevance (25%)
    // Can we detect a "Skills" section and does it contain our keywords?
    // Or simpler: Density of technical keywords.
    // For this engine, we'll verify if high-priority technical skills appear multiple times 
    // or if the resume explicitly lists them in a way we can detect (reusing foundKeywords for now).
    // Let's make it distinct: Skills Relevance is specifically about the Technical subset.
    
    int technicalFoundCount = 0;
    for (var tech in technicalKeywords) {
      if (normalizedText.contains(tech.toLowerCase())) {
        technicalFoundCount++;
      }
    }
    double skillsRelevanceRaw = 0.0;
    if (technicalKeywords.isNotEmpty) {
      skillsRelevanceRaw = (technicalFoundCount / technicalKeywords.length) * 100;
    }

    // 5. Component 3: Experience Relevance (15%)
    // Check for years of experience and role titles
    double experienceRaw = 0.0;
    
    // Check for years
    final RegExp yearRegex = RegExp(r'(\d+)\s*(?:years?|yrs?)\s*(?:of)?\s*experience', caseSensitive: false);
    final RegExp yearRegex2 = RegExp(r'experience\s*:\s*(\d+)\s*(?:years?|yrs?)', caseSensitive: false);
    
    int yearsDetected = 0;
    final match1 = yearRegex.firstMatch(normalizedText);
    final match2 = yearRegex2.firstMatch(normalizedText);
    
    if (match1 != null) {
      yearsDetected = int.tryParse(match1.group(1) ?? '0') ?? 0;
    } else if (match2 != null) {
      yearsDetected = int.tryParse(match2.group(1) ?? '0') ?? 0;
    }

    // Heuristic: 
    // 0-1 yr: 40
    // 1-3 yr: 70
    // 3-5 yr: 90
    // 5+ yr: 100
    if (yearsDetected >= 5) {
      experienceRaw = 100;
    } else if (yearsDetected >= 3) {
      experienceRaw = 90;
    } else if (yearsDetected >= 1) {
      experienceRaw = 70;
    } else {
      experienceRaw = 40;
    }

    // Check for job titles related to role in text
    // E.g. if applying for Flutter Dev, finding "mobile developer" or "flutter engineer" boosts this.
    // We'll simulate this by checking if the Role Name itself appears in text.
    String roleName = targetRole.toString().split('.').last.replaceAll(RegExp(r'(?=[A-Z])'), ' ').toLowerCase();
    if (normalizedText.contains(roleName.trim())) {
      experienceRaw = min(100, experienceRaw + 20);
    }

    // 6. Component 4: Structure & Formatting (10%)
    // Check for standard headers
    List<String> expectedHeaders = ['experience', 'education', 'skills', 'summary', 'projects'];
    int headersFound = 0;
    for (var header in expectedHeaders) {
      if (normalizedText.contains(header)) headersFound++;
    }
    double structureRaw = (headersFound / expectedHeaders.length) * 100;
    
    // Check email/phone presence
    bool hasEmail = RegExp(r'\b[\w\.-]+@[\w\.-]+\.\w{2,4}\b').hasMatch(normalizedText);
    bool hasPhone = RegExp(r'\b\d{3}[-.]?\d{3}[-.]?\d{4}\b').hasMatch(normalizedText);
    if (hasEmail) structureRaw = min(100, structureRaw + 10);
    if (hasPhone) structureRaw = min(100, structureRaw + 10);


    // 7. Component 5: Action Verbs (10%)
    int verbCount = 0;
    for (var verb in RoleKeywordBank.actionVerbs) {
      if (normalizedText.contains(verb)) verbCount++;
    }
    // If we find at least 5 distinct strong verbs -> 100% for this component
    double verbsRaw = min(100, (verbCount / 5) * 100);

    // 8. Final Weighted Calculation
    double finalScore = 
        (keywordMatchRaw * 0.40) +
        (skillsRelevanceRaw * 0.25) +
        (experienceRaw * 0.15) +
        (structureRaw * 0.10) +
        (verbsRaw * 0.10);
    
    // Cap at 100
    finalScore = min(100, finalScore);
    
    return ATSScoreBreakdown(
      overallScore: double.parse(finalScore.toStringAsFixed(1)),
      keywordMatchScore: double.parse(keywordMatchRaw.toStringAsFixed(1)),
      skillsRelevanceScore: double.parse(skillsRelevanceRaw.toStringAsFixed(1)),
      experienceRelevanceScore: double.parse(experienceRaw.toStringAsFixed(1)),
      structureScore: double.parse(structureRaw.toStringAsFixed(1)),
      actionVerbsScore: double.parse(verbsRaw.toStringAsFixed(1)),
      matchedKeywords: foundKeywords,
      missingKeywords: missingKeywords,
    );
  }
}
