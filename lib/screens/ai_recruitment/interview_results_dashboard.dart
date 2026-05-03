import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:hr360/services/ai_recruitment_service.dart';
import 'package:intl/intl.dart';

class InterviewResultsDashboard extends StatelessWidget {
  const InterviewResultsDashboard({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Recruitment Dashboard'),
        backgroundColor: Colors.deepPurple,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _SummaryCards(),
            const SizedBox(height: 24),
            const Text(
              'Candidate Results',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Expanded(child: _CandidateResultsList()),
          ],
        ),
      ),
    );
  }
}

class _SummaryCards extends StatelessWidget {
  const _SummaryCards({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final service = Provider.of<AIRecruitmentService>(context);
    final total = service.results.length;
    final avgResumeScore = total == 0
        ? 0
        : service.results.map((e) => e.resumeScore).reduce((a, b) => a + b) / total;
    final avgInterviewScore = total == 0
        ? 0
        : service.results.map((e) => e.interviewScore).reduce((a, b) => a + b) / total;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _InfoCard(
          title: 'Total Candidates',
          value: total.toString(),
          icon: Icons.people,
          color: Colors.indigo,
        ),
        _InfoCard(
          title: 'Avg Resume Score',
          value: avgResumeScore.toStringAsFixed(1),
          icon: Icons.description,
          color: Colors.teal,
        ),
        _InfoCard(
          title: 'Avg Interview Score',
          value: avgInterviewScore.toStringAsFixed(1),
          icon: Icons.mic,
          color: Colors.orange,
        ),
      ],
    );
  }
}

class _InfoCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _InfoCard({
    Key? key,
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Card(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        elevation: 4,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 32, color: color),
              const SizedBox(height: 12),
              Text(value,
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text(title, style: const TextStyle(fontSize: 14, color: Colors.grey)),
            ],
          ),
        ),
      ),
    );
  }
}

class _CandidateResultsList extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final service = Provider.of<AIRecruitmentService>(context);
    final results = service.results;

    if (results.isEmpty) {
      return const Center(
        child: Text('No AI recruitment data available.', style: TextStyle(fontSize: 16)),
      );
    }

    return ListView.separated(
      itemCount: results.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final result = results[index];
        return ListTile(
          leading: CircleAvatar(
            backgroundColor: result.isPassed ? Colors.green : Colors.red,
            child: Text(result.candidateName[0].toUpperCase()),
          ),
          title: Text(result.candidateName),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Resume Score: ${result.resumeScore.toStringAsFixed(1)}'),
              Text('Interview Score: ${result.interviewScore.toStringAsFixed(1)}'),
              Text('Applied: ${DateFormat.yMMMd().format(result.appliedAt)}'),
            ],
          ),
          trailing: Icon(
            result.isPassed ? Icons.check_circle : Icons.error,
            color: result.isPassed ? Colors.green : Colors.red,
          ),
          onTap: () {
            // Could navigate to detailed view later
          },
        );
      },
    );
  }
}
