import 'package:flutter/material.dart';

class RealTimeUpdatesWidget extends StatelessWidget {
  const RealTimeUpdatesWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.update, color: Colors.blue),
              const SizedBox(width: 8),
              Text(
                'Real-Time Updates',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildUpdatesList(),
        ],
      ),
    );
  }

  Widget _buildUpdatesList() {
    return Column(
      children: [
        _buildUpdateItem(
          'System Health',
          'All systems operational',
          Icons.check_circle,
          Colors.green,
          '2 minutes ago',
        ),
        const SizedBox(height: 12),
        _buildUpdateItem(
          'Employee Check-ins',
          '247 employees checked in today',
          Icons.people,
          Colors.blue,
          '5 minutes ago',
        ),
        const SizedBox(height: 12),
        _buildUpdateItem(
          'Performance Alerts',
          '3 employees need attention',
          Icons.warning,
          Colors.orange,
          '10 minutes ago',
        ),
      ],
    );
  }

  Widget _buildUpdateItem(
    String title,
    String description,
    IconData icon,
    Color color,
    String time,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  description,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                  ),
                ),
                Text(
                  time,
                  style: const TextStyle(
                    fontSize: 10,
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
