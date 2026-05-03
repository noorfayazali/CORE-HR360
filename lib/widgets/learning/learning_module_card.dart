import 'package:flutter/material.dart';

class LearningModuleCard extends StatelessWidget {
  final Map<String, dynamic> module;
  final VoidCallback? onTap;

  const LearningModuleCard({
    super.key,
    required this.module,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final status = module['status'] ?? 'not_started';
    final difficulty = module['difficulty'] ?? 0.0;
    final estimatedTime = module['estimated_time'] ?? 0;
    final score = module['score'] ?? 0.0;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              _buildStatusIcon(status),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      module['title'] ?? 'Module',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        _buildInfoChip(
                          Icons.access_time,
                          '$estimatedTime min',
                        ),
                        const SizedBox(width: 8),
                        _buildInfoChip(
                          Icons.trending_up,
                          _getDifficultyLabel(difficulty),
                        ),
                        if (status == 'completed' && score > 0)
                          ...[
                            const SizedBox(width: 8),
                            _buildInfoChip(
                              Icons.grade,
                              '${score.toStringAsFixed(0)}%',
                            ),
                          ],
                      ],
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right,
                color: Colors.grey[400],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusIcon(String status) {
    IconData icon;
    Color color;

    switch (status) {
      case 'completed':
        icon = Icons.check_circle;
        color = Colors.green;
        break;
      case 'in_progress':
        icon = Icons.play_circle_fill;
        color = Colors.blue;
        break;
      case 'not_started':
      default:
        icon = Icons.radio_button_unchecked;
        color = Colors.grey;
        break;
    }

    return Icon(
      icon,
      color: color,
      size: 24,
    );
  }

  Widget _buildInfoChip(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 12,
            color: Colors.grey[600],
          ),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              fontSize: 10,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  String _getDifficultyLabel(double difficulty) {
    if (difficulty >= 0.8) return 'Hard';
    if (difficulty >= 0.6) return 'Medium';
    return 'Easy';
  }
}
