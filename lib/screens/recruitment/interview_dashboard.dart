import 'package:flutter/material.dart';
import 'package:hr360/screens/recruitment/google_meet_interview_dialog.dart';
import 'package:hr360/repositories/recruitment_repository.dart';

import 'package:hr360/screens/recruitment/ai_video_interview_screen.dart';

class InterviewDashboard extends StatefulWidget {
  const InterviewDashboard({super.key});

  @override
  State<InterviewDashboard> createState() => _InterviewDashboardState();
}

class _InterviewDashboardState extends State<InterviewDashboard> {
  late Future<List<Map<String, dynamic>>> _interviewsFuture;
  final RecruitmentRepository _repository = RecruitmentRepository();

  @override
  void initState() {
    super.initState();
    _refreshInterviews();
  }

  void _refreshInterviews() {
    setState(() {
      _interviewsFuture = _repository.getScheduledInterviews();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Interview Dashboard'),
        backgroundColor: Colors.teal,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refreshInterviews,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (context) => const AIVideoInterviewScreen()),
          ).then((_) => _refreshInterviews());
        },
        backgroundColor: Colors.teal,
        child: const Icon(Icons.add),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _interviewsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
             // More friendly error for presentation/demo
             return Center(
               child: Column(
                 mainAxisAlignment: MainAxisAlignment.center,
                 children: [
                   const Icon(Icons.error_outline, size: 48, color: Colors.orange),
                   const SizedBox(height: 16),
                   const Text('Could not load interviews'),
                   const SizedBox(height: 8),
                   TextButton(
                     onPressed: _refreshInterviews,
                     child: const Text('Retry'),
                   ),
                 ],
               ),
             );
          }

          final interviews = snapshot.data ?? [];

          if (interviews.isEmpty) {
             return Center(
               child: Column(
                 mainAxisAlignment: MainAxisAlignment.center,
                 children: [
                   Icon(Icons.event_busy, size: 64, color: Colors.grey[300]),
                   const SizedBox(height: 16),
                   Text(
                     'No interviews scheduled yet',
                     style: TextStyle(color: Colors.grey[600], fontSize: 16),
                   ),
                 ],
               ),
             );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: interviews.length,
            itemBuilder: (context, index) {
              final interview = interviews[index];
              final candidateName = interview['candidate_name_derived'] ?? interview['email'] ?? 'Unknown Candidate';
              
              return Card(
                elevation: 3,
                margin: const EdgeInsets.only(bottom: 16),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                       Row(
                         mainAxisAlignment: MainAxisAlignment.spaceBetween,
                         children: [
                           Text(
                             candidateName,
                             style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                           ),
                           Container(
                             padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                             decoration: BoxDecoration(
                               color: Colors.blue[50],
                               borderRadius: BorderRadius.circular(8),
                               border: Border.all(color: Colors.blue.shade200),
                             ),
                             child: Text(
                               interview['status']?.toString().toUpperCase() ?? 'SCHEDULED',
                               style: TextStyle(color: Colors.blue[800], fontSize: 12),
                             ),
                           ),
                         ],
                       ),
                       const SizedBox(height: 8),
                       Text('Position: ${interview['job_role']}', style: const TextStyle(color: Colors.black54)),
                       // Only show score if it exists and is not null
                       if (interview['final_score'] != null)
                         Text('Score: ${interview['final_score']}', style: const TextStyle(color: Colors.black54)),
                       
                       const SizedBox(height: 16),
                       Row(
                         children: [
                           const Icon(Icons.access_time, size: 16, color: Colors.grey),
                           const SizedBox(width: 4),
                           Text(
                             '${interview['scheduled_date']} ${interview['scheduled_time']}', 
                             style: const TextStyle(color: Colors.grey)
                           ),
                           const Spacer(),
                           ElevatedButton.icon(
                             onPressed: () => _startInterview(interview),
                             icon: const Icon(Icons.video_call),
                             label: const Text('Start Interview'),
                             style: ElevatedButton.styleFrom(
                               backgroundColor: Colors.teal,
                               foregroundColor: Colors.white,
                             ),
                           ),
                         ],
                       ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  void _startInterview(Map<String, dynamic> interview) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => GoogleMeetInterviewDialog(
        candidateName: interview['candidate_name_derived'] ?? 'Candidate',
        isVideo: true,
        onComplete: () {
          _showSummaryDialog(interview);
        },
      ),
    );
  }

  void _showSummaryDialog(Map<String, dynamic> interview) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Interview Completed'),
        content: const Text('Interview has been recorded and analysed.'),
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
