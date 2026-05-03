import 'package:flutter/material.dart';
import 'package:hr360/services/video_interview_service.dart';
import 'package:flutter/foundation.dart';
import 'package:video_player/video_player.dart';
import 'dart:io';
import 'package:provider/provider.dart';
import 'package:hr360/services/auth_service.dart';
import 'package:hr360/repositories/recruitment_repository.dart';

class InterviewResultsScreen extends StatefulWidget {
  const InterviewResultsScreen({super.key});

  @override
  State<InterviewResultsScreen> createState() => _InterviewResultsScreenState();
}

class _InterviewResultsScreenState extends State<InterviewResultsScreen> {
  final VideoInterviewService _interviewService = VideoInterviewService();
  bool _isLoading = true;
  List<Map<String, dynamic>> _interviews = [];

  @override
  void initState() {
    super.initState();
    _loadInterviews();
  }

  Future<void> _loadInterviews() async {
    try {
      final interviews = await _interviewService.getAllInterviews();
      setState(() {
        _interviews = interviews;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        debugPrint('Error loading interviews: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Interview Results')),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator())
        : ListView.builder(
            itemCount: _interviews.length,
            itemBuilder: (context, index) {
              final interview = _interviews[index];
              return Card(
                margin: const EdgeInsets.all(8.0),
                child: ListTile(
                  title: Text(interview['candidate_name'] ?? 'Unknown Candidate'),
                  subtitle: Text('${interview['position']} • ${interview['confidence_score']}% Confidence'),
                  trailing: const Icon(Icons.arrow_forward_ios),
                  onTap: () => _showInterviewDetails(interview),
                ),
              );
            },
          ),
    );
  }

  void _showInterviewDetails(Map<String, dynamic> interview) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => InterviewDetailScreen(interview: interview),
      ),
    );
  }
}

class InterviewDetailScreen extends StatefulWidget {
  final Map<String, dynamic> interview;

  const InterviewDetailScreen({super.key, required this.interview});

  @override
  State<InterviewDetailScreen> createState() => _InterviewDetailScreenState();
}

class _InterviewDetailScreenState extends State<InterviewDetailScreen> {
  VideoPlayerController? _videoController;
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    _initializeVideo();
  }

  Future<void> _initializeVideo() async {
    final path = widget.interview['video_path'];
    if (path == null) return;

    if (kIsWeb) {
      // On Web, the path is likely a Blob URL or a network URL
      _videoController = VideoPlayerController.networkUrl(Uri.parse(path));
    } else {
      // On Mobile/Desktop, it's a file path
      if (File(path).existsSync()) {
        _videoController = VideoPlayerController.file(File(path));
      } else {
        return;
      }
    }

    await _videoController!.initialize();
    if (mounted) {
       setState(() {
         _isInitialized = true;
       });
    }
  }

  @override
  void dispose() {
    _videoController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final analysis = widget.interview;
    
    return Scaffold(
      appBar: AppBar(title: Text(analysis['candidate_name'] ?? 'Interview Details')),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: 16 / 9,
              child: Container(
                color: Colors.black,
                child: _isInitialized
                    ? Stack(
                        alignment: Alignment.bottomCenter,
                        children: [
                          VideoPlayer(_videoController!),
                          VideoProgressIndicator(_videoController!, allowScrubbing: true),
                          FloatingActionButton(
                            mini: true,
                            onPressed: () {
                              setState(() {
                                _videoController!.value.isPlaying
                                    ? _videoController!.pause()
                                    : _videoController!.play();
                              });
                            },
                            child: Icon(
                              _videoController!.value.isPlaying ? Icons.pause : Icons.play_arrow,
                            ),
                          ),
                        ],
                      )
                    : const Center(child: Text('Video not available', style: TextStyle(color: Colors.white))),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildScoreCard('AI Confidence', '${analysis['confidence_score']}%', Colors.blue),
                  const SizedBox(height: 10),
                  _buildScoreCard('Sentiment', analysis['sentiment'] == 1.0 ? 'Positive' : 'Neutral/Negative', Colors.green),
                  const SizedBox(height: 20),
                  const Text('AI Recommendation:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: Text(analysis['recommendation'] ?? 'No recommendation available.'),
                  ),
                  const SizedBox(height: 30),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _scheduleHRRound,
                          icon: const Icon(Icons.calendar_month),
                          label: const Text('Schedule HR Round'),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _hireCandidate,
                          icon: const Icon(Icons.check_circle),
                          label: const Text('Approve & Hire'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScoreCard(String title, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: color)),
          Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color)),
        ],
      ),
    );
  }
  Future<void> _scheduleHRRound() async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (date == null) return;
    
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (time == null) return;
    
    final scheduledDateTime = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    
    try {
      final repo = RecruitmentRepository();
      await repo.scheduleHRRound(
        widget.interview['candidate_id'] ?? widget.interview['id'] ?? '', 
        widget.interview['position'] ?? 'Candidate', 
        scheduledDateTime
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('HR Round Scheduled Successfully'), backgroundColor: Colors.green));
        Navigator.pop(context);
      }
    } catch(e) {
       if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
    }
  }

  Future<void> _hireCandidate() async {
    try {
      final auth = Provider.of<AuthService>(context, listen: false);
      final tenantId = auth.currentUser?.tenantId ?? 'default_tenant';
      final repo = RecruitmentRepository();
      
      await repo.hireCandidate(
        widget.interview['candidate_id'] ?? widget.interview['id'] ?? '', 
        tenantId, 
        widget.interview['position'] ?? 'Employee'
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Candidate Approved & Hired Successfully'), backgroundColor: Colors.green));
        Navigator.pop(context);
      }
    } catch(e) {
       if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
    }
  }
}
