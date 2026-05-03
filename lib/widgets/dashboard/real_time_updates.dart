import 'package:flutter/material.dart';

class RealTimeUpdatesWidget extends StatelessWidget {
  const RealTimeUpdatesWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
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
              const Icon(Icons.notifications_active, color: Colors.blue),
              const SizedBox(width: 8),
              Text(
                'Real-time Updates',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildRealTimeNotifications(),
          const SizedBox(height: 16),
          _buildLiveUpdatesList(),
        ],
      ),
    );
  }

  Widget _buildRealTimeNotifications() {
    return Column(
      children: [
        _buildNotificationItem(
          'New employee onboarded',
          'John Doe joined the Engineering team',
          Icons.person_add,
          Colors.green,
        ),
        _buildNotificationItem(
          'Leave approved',
          'Sarah Smith approved 3 days leave',
          Icons.check_circle,
              Colors.green,
        ),
        _buildNotificationItem(
          'Performance review due',
          'Performance review for Jane Smith is due',
          Icons.calendar_today,
              Colors.orange,
        ),
      ],
    );
  }

  Widget _buildLiveUpdatesList() {
    return Column(
      children: [
        _buildUpdateItem(
          'Real-time attendance tracking',
          '98% attendance rate today',
          Icons.people,
          Colors.green,
        ),
        _buildUpdateItem(
          'Live chatbot integration',
          '24/7 AI support available',
          Icons.chat,
          Colors.blue,
        ),
        _buildUpdateItem(
          'Instant alerts system',
          'Real-time notifications enabled',
          Icons.notifications,
          Colors.orange,
        ),
      ],
    );
  }

  Widget _buildNotificationItem(String title, String description, IconData icon, Color color) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
                Text(description, style: const TextStyle(fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUpdateItem(String title, String description, IconData icon, Color color) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
                Text(description, style: const TextStyle(fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
