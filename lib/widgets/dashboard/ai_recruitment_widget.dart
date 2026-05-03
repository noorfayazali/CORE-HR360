import 'package:flutter/material.dart';
import 'package:hr360/routes/app_routes.dart';
import 'package:hr360/services/navigation_service.dart';

class AIRecruitmentWidget extends StatelessWidget {
  const AIRecruitmentWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: () => NavigationService.instance.navigateTo(AppRoutes.aiRecruitment),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.smart_toy, color: Theme.of(context).primaryColor, size: 28),
                  const SizedBox(width: 8),
                  Text(
                    'AI Recruitment',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _buildAIStats(context),
              const SizedBox(height: 16),
              _buildQuickActions(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAIStats(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        _buildStatCard(
          context,
          'AI Screened',
          '247',
          Icons.filter_list,
          Colors.blue,
        ),
        _buildStatCard(
          context,
          'Interviews',
          '18',
          Icons.video_call,
          Colors.green,
        ),
        _buildStatCard(
          context,
          'Success Rate',
          '94%',
          Icons.trending_up,
          Colors.purple,
        ),
      ],
    );
  }

  Widget _buildStatCard(
    BuildContext context,
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Column(
      children: [
        Icon(icon, color: color, size: 32),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: Colors.grey,
          ),
        ),
      ],
    );
  }

  Widget _buildQuickActions(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: ElevatedButton.icon(
            onPressed: () => NavigationService.instance.navigateTo(AppRoutes.aiRecruitment),
            icon: const Icon(Icons.auto_awesome),
            label: const Text('Screen Resumes'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).primaryColor,
              foregroundColor: Colors.white,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () => NavigationService.instance.navigateTo(AppRoutes.aiRecruitment),
            icon: const Icon(Icons.video_call),
            label: const Text('Video Interviews'),
          ),
        ),
      ],
    );
  }
}
