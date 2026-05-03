import 'package:flutter/material.dart';

import 'package:hr360/screens/recruitment/google_meet_interview_dialog.dart';
import 'package:hr360/services/gamified_recruitment_service.dart';
import 'package:hr360/services/ai_resume_service.dart';
import 'package:hr360/services/recruitment_service.dart'; // Added
import 'package:hr360/screens/recruitment/ai_video_interview_screen.dart';

class RecruitmentDashboard extends StatefulWidget {
  const RecruitmentDashboard({super.key});

  @override
  State<RecruitmentDashboard> createState() => _RecruitmentDashboardState();
}

class _RecruitmentDashboardState extends State<RecruitmentDashboard> {
  final AIResumeService _resumeService = AIResumeService();
  final GamifiedRecruitmentService _gamifiedService = GamifiedRecruitmentService();
  final RecruitmentService _recruitmentService = RecruitmentService();

  List<Map<String, dynamic>> _candidates = [];
  List<Map<String, dynamic>> _screeningResults = [];
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _initializeServices();
  }

  Future<void> _initializeServices() async {
    setState(() => _isLoading = true);
    try {
      await _resumeService.initialize();
      await _gamifiedService.initialize();
      await _recruitmentService.initialize(); // Ensure it's ready
      if (!mounted) return;
      await _loadCandidates();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Failed to initialize AI services: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _loadCandidates() async {
    setState(() => _isLoading = true);
    try {
       // Fetch real candidates
       final candidates = await _recruitmentService.getCandidates();
       _candidates = candidates; // Keep original list structure or adapt map
       
       // Note: If candidates list is empty, we might want to show mock data for demo or empty message.
       // For now, let's keep mock data ONLY if DB is empty to avoid confusion for first run, 
       // but user specifically asked for their 8 people. So if empty, show empty.
       
       if (_candidates.isEmpty) {
          // Optional: Restore mock data for test driving if strictly needed, 
          // but for "Debugging Missing Employees" we want truth.
          // _candidates = _getMockCandidates();
       }
       
       // Screen resumes if needed, or just display names.
       // Legacy logic was: _screeningResults = await _resumeService.screenResumes(_candidates);
       // We should preserve this if we want the "AI Score".
       
       if (_candidates.isNotEmpty) {
         try {
           _screeningResults = await _resumeService.screenResumes(_candidates);
         } catch (e) {
            debugPrint('Screening failed (maybe format mismatch): $e');
            // Fallback: use candidates as results without scores
            _screeningResults = _candidates;
         }
       } else {
         _screeningResults = [];
       }

    } catch (e) {
       _errorMessage = 'Error loading candidates: $e';
    } finally {
       if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AI-Powered Recruitment'),
        backgroundColor: Colors.blue[800],
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.error_outline, size: 64, color: Colors.red),
                        const SizedBox(height: 16),
                        const Text(
                          'Initialization Error',
                          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _errorMessage!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 16, color: Colors.grey),
                        ),
                        const SizedBox(height: 24),
                        ElevatedButton(
                          onPressed: () => _initializeServices(),
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildAnalyticsCard(),
                      const SizedBox(height: 20),
                      _buildScreeningResults(),
                      const SizedBox(height: 20),
                      _buildActionButtons(),
                    ],
                  ),
                ),
    );
  }

  Widget _buildAnalyticsCard() {
    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Recruitment Analytics',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatItem('Total Candidates', _candidates.length.toString()),
                _buildStatItem('Screened', _screeningResults.length.toString()),
                _buildStatItem('Passed', _screeningResults.length.toString()),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        Text(label, style: const TextStyle(color: Colors.grey)),
      ],
    );
  }

  Widget _buildScreeningResults() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Screening Results',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        ..._screeningResults.map((candidate) => _buildCandidateCard(candidate)),
      ],
    );
  }



  Widget _buildCandidateCard(Map<String, dynamic> candidate) {
    // Safely extract fields with fallbacks
    final firstName = candidate['first_name'] as String?;
    final lastName = candidate['last_name'] as String?;
    final fullName = (firstName != null || lastName != null) 
        ? '${firstName ?? ''} ${lastName ?? ''}'.trim()
        : null;
    final name = candidate['name'] ?? fullName ?? 'Unknown Candidate';
    final experience = candidate['experience'] ?? candidate['experience_years'] ?? 0;
    final score = candidate['ai_score'] ?? candidate['overall_score'] ?? 0.0;
    final result = candidate['screening_result'] ?? candidate['recommendation'] ?? 'Pending';
    final isHired = candidate['status'] == 'hired';

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        title: Text(name),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Experience: $experience years'),
            Text('AI Score: ${(score is num) ? score.toStringAsFixed(1) : 'N/A'}'),
            Text('Result: $result'),
            if (isHired) 
              const Text('Status: HIRED', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!isHired)
              IconButton(
                icon: const Icon(Icons.person_add, color: Colors.green),
                tooltip: 'Hire Candidate',
                onPressed: () => _hireCandidate(candidate),
              ),

             IconButton(
              icon: const Icon(Icons.video_call),
              tooltip: 'Video Interview',
              onPressed: () => _startVideoInterview(candidate),
            ),
            IconButton(
              icon: const Icon(Icons.calendar_today),
              tooltip: 'Schedule Interview',
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => AIVideoInterviewScreen(
                      initialEmail: candidate['email'],
                      initialName: candidate['name'],
                    ),
                  ),
                );
              },
            ),
            IconButton(
              icon: const Icon(Icons.games),
              onPressed: () => _startGamifiedChallenge(candidate),
            ),
          ],
        ),
      ),
    );
  }

  void _hireCandidate(Map<String, dynamic> candidate) async {
     try {
       setState(() => _isLoading = true);
       final id = candidate['id'];
       if (id == null) throw Exception('Candidate ID missing');
       
       await _recruitmentService.hireCandidate(id);
       
       if (mounted) {
         ScaffoldMessenger.of(context).showSnackBar(
           SnackBar(content: Text('${candidate['name'] ?? 'Candidate'} hired successfully!'))
         );
         _loadCandidates(); // Refresh list
       }
     } catch (e) {
       if (mounted) {
         ScaffoldMessenger.of(context).showSnackBar(
           SnackBar(content: Text('Error hiring candidate: $e'), backgroundColor: Colors.red)
         );
       }
     } finally {
       if (mounted) setState(() => _isLoading = false);
     }
  }

  Widget _buildActionButtons() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        ElevatedButton.icon(
          icon: const Icon(Icons.upload_file),
          label: const Text('Upload Resumes'),
          onPressed: _uploadResumes,
        ),
        ElevatedButton.icon(
          icon: const Icon(Icons.analytics),
          label: const Text('View Analytics'),
          onPressed: _viewAnalytics,
        ),
      ],
    );
  }



  void _startVideoInterview(Map<String, dynamic> candidate) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Video Interview'),
        content: Text('Start video interview with ${candidate['name']}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _conductVideoInterview(candidate);
            },
            child: const Text('Start'),
          ),
        ],
      ),
    );
  }

  void _startGamifiedChallenge(Map<String, dynamic> candidate) async {
    try {
      await _gamifiedService.createChallenge(
        position: candidate['desired_position'],
        department: 'Engineering',
        difficulty: 'medium',
      );
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gamified challenge created for ${candidate['name']}')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error creating challenge: $e')),
        );
      }
    }
  }

  void _uploadResumes() async {
    try {
      // Show loading indicator
      setState(() => _isLoading = true);

      // Upload and analyze resume
      final candidate = await _resumeService.uploadAndAnalyzeResume();

      if (!mounted) return; // Check if widget is still in tree

      // Add to candidates list
      setState(() {
        _candidates.add(candidate);
        _isLoading = false;
      });

      // Re-screen all candidates to update results
      _screeningResults = await _resumeService.screenResumes(_candidates);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Resume uploaded successfully! Candidate: ${candidate['name']}')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to upload resume: $e')),
      );
    }
  }

  void _viewAnalytics() async {
    final analytics = await _resumeService.getScreeningAnalytics();
    if (mounted) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Screening Analytics'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Total Screened: ${analytics['total_screened']}'),
              Text('Passed: ${analytics['passed']}'),
              Text('Failed: ${analytics['failed']}'),
              Text('Average Score: ${analytics['average_score']?.toStringAsFixed(2)}'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    }
  }

  void _conductVideoInterview(Map<String, dynamic> candidate) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => GoogleMeetInterviewDialog(
        candidateName: candidate['name'],
        isVideo: true,
        onComplete: () {
          _showInterviewResults();
        },
      ),
    );
  }



  void _showInterviewResults() {
       final analysis = {
         'confidence': '85%',
         'sentiment': 'Positive',
         'recommendation': 'Strong Hire'
       };

        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Interview Analysis'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Confidence: ${analysis['confidence']}'),
                Text('Sentiment: ${analysis['sentiment']}'),
                Text('Recommendation: ${analysis['recommendation']}'),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
            ],
          ),
        );
  }
}






