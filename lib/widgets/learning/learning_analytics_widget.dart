import 'package:flutter/material.dart';

class LearningAnalyticsWidget extends StatelessWidget {
  final Map<String, dynamic> analytics;

  const LearningAnalyticsWidget({
    super.key,
    required this.analytics,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Learning Analytics',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 16),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          children: [
            _buildAnalyticsCard(
              context,
              'Modules Completed',
              analytics['total_modules_completed']?.toString() ?? '0',
              Icons.check_circle,
              Colors.green,
            ),
            _buildAnalyticsCard(
              context,
              'Average Score',
              '${analytics['average_score'] ?? '0'}%',
              Icons.grade,
              Colors.blue,
            ),
            _buildAnalyticsCard(
              context,
              'Time Spent',
              '${analytics['total_time_spent'] ?? 0} min',
              Icons.access_time,
              Colors.orange,
            ),
            _buildAnalyticsCard(
              context,
              'Completion Rate',
              '${(analytics['completion_rate'] ?? 0).toStringAsFixed(1)}%',
              Icons.trending_up,
              Colors.purple,
            ),
          ],
        ),
        const SizedBox(height: 24),
        _buildProgressSection(context),
      ],
    );
  }

  Widget _buildAnalyticsCard(
    BuildContext context,
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 32,
              color: color,
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: Theme.of(context).textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressSection(BuildContext context) {
    final completionRate = analytics['completion_rate'] as double? ?? 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Overall Progress',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        LinearProgressIndicator(
          value: completionRate / 100,
          backgroundColor: Colors.grey[300],
          valueColor: AlwaysStoppedAnimation<Color>(
            completionRate >= 80 ? Colors.green : completionRate >= 60 ? Colors.orange : Colors.red,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          '${completionRate.toStringAsFixed(1)}% completion rate',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }
}
