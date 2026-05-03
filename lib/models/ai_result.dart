class AIResult {
  final String candidateName;
  final double resumeScore;
  final double interviewScore;
  final DateTime appliedAt;
  final bool isPassed;

  AIResult({
    required this.candidateName,
    required this.resumeScore,
    required this.interviewScore,
    required this.appliedAt,
    required this.isPassed,
  });

  factory AIResult.fromJson(Map<String, dynamic> json) {
    return AIResult(
      candidateName: json['candidate_name'] ?? '',
      resumeScore: (json['resume_score'] ?? 0).toDouble(),
      interviewScore: (json['interview_score'] ?? 0).toDouble(),
      appliedAt: DateTime.tryParse(json['applied_at'] ?? '') ?? DateTime.now(),
      isPassed: json['is_passed'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
        'candidate_name': candidateName,
        'resume_score': resumeScore,
        'interview_score': interviewScore,
        'applied_at': appliedAt.toIso8601String(),
        'is_passed': isPassed,
      };
}
