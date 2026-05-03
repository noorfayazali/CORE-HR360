import 'package:flutter/material.dart';
import 'package:hr360/routes/app_routes.dart';

class AIRecruitmentBoard extends StatelessWidget {
  const AIRecruitmentBoard({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Recruitment Board'),
        elevation: 0,
      ),
      body: Container(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            const Text(
              'Select Recruitment Module',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 32),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Option 1: AI Resume Screening
                  Expanded(
                    child: _buildModuleCard(
                      context,
                      title: 'AI Resume Screening',
                      icon: Icons.description,
                      color: Colors.blue.shade700,
                      description: 'Scan resumes, extract skills, and get instant AI scoring.',
                      onTap: () => Navigator.pushNamed(context, AppRoutes.aiResumeScreening),
                    ),
                  ),
                  const SizedBox(width: 24),
                  // Option 2: AI Video Interview
                  Expanded(
                    child: _buildModuleCard(
                      context,
                      title: 'AI Video Interview',
                      icon: Icons.video_camera_front,
                      color: Colors.purple.shade700,
                      description: 'Automated video interviews with AI analysis and scoring.',
                      onTap: () => Navigator.pushNamed(context, AppRoutes.aiVideoInterview),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            const SizedBox(height: 32),
            OutlinedButton.icon(
              onPressed: () => Navigator.pushNamed(context, AppRoutes.interviewResults),
              icon: const Icon(Icons.analytics_outlined),
              label: const Text('View Interview Results Dashboard'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.all(20),
                textStyle: const TextStyle(fontSize: 18),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModuleCard(
    BuildContext context, {
    required String title,
    required IconData icon,
    required Color color,
    required String description,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 64, color: color),
              ),
              const SizedBox(height: 24),
              Text(
                title,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                description,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: Colors.grey[600],
                ),
              ),
              const SizedBox(height: 32),
              FilledButton.icon(
                onPressed: onTap,
                icon: const Icon(Icons.arrow_forward),
                label: const Text('Access Module'),
                style: FilledButton.styleFrom(
                  backgroundColor: color,
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
