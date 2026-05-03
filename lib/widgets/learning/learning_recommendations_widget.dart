import 'package:flutter/material.dart';

class LearningRecommendationsWidget extends StatelessWidget {
  final Map<String, dynamic> recommendation;

  const LearningRecommendationsWidget({
    super.key,
    required this.recommendation,
  });

  @override
  Widget build(BuildContext context) {
    final type = recommendation['type'] ?? 'general';
    final title = recommendation['title'] ?? 'Recommendation';
    final description = recommendation['description'] ?? '';
    final priority = recommendation['priority'] ?? 'medium';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _buildTypeIcon(type),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                _buildPriorityChip(priority),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              description,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                TextButton.icon(
                  onPressed: () {
                    // Recommendation action not implemented yet
                  },
                  icon: const Icon(Icons.play_arrow, size: 16),
                  label: const Text('Start Learning'),
                  style: TextButton.styleFrom(
                    foregroundColor: _getPriorityColor(priority),
                  ),
                ),
                const SizedBox(width: 8),
                TextButton.icon(
                  onPressed: () {
                    // Dismiss action not implemented yet
                  },
                  icon: const Icon(Icons.close, size: 16),
                  label: const Text('Dismiss'),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.grey,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTypeIcon(String type) {
    IconData icon;
    Color color;

    switch (type) {
      case 'remedial':
        icon = Icons.refresh;
        color = Colors.red;
        break;
      case 'skill_enhancement':
        icon = Icons.trending_up;
        color = Colors.blue;
        break;
      case 'career_development':
        icon = Icons.work;
        color = Colors.green;
        break;
      default:
        icon = Icons.lightbulb;
        color = Colors.orange;
        break;
    }

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(
        icon,
        color: color,
        size: 20,
      ),
    );
  }

  Widget _buildPriorityChip(String priority) {
    Color color;
    String label;

    switch (priority) {
      case 'high':
        color = Colors.red;
        label = 'High Priority';
        break;
      case 'medium':
        color = Colors.orange;
        label = 'Medium Priority';
        break;
      case 'low':
        color = Colors.green;
        label = 'Low Priority';
        break;
      default:
        color = Colors.grey;
        label = 'Normal';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          color: color,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Color _getPriorityColor(String priority) {
    switch (priority) {
      case 'high':
        return Colors.red;
      case 'medium':
        return Colors.orange;
      case 'low':
        return Colors.green;
      default:
        return Colors.blue;
    }
  }
}
