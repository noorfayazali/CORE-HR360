import 'package:flutter/material.dart';
import 'package:hr360/screens/ai_chatbot_screen.dart';
import 'package:hr360/screens/advanced_analytics_screen.dart';
import 'package:hr360/screens/reports/reports_screen.dart';
import 'package:hr360/screens/performance/performance_screen.dart';

class ModernUIComponents extends StatelessWidget {
  const ModernUIComponents({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Modern UI Components',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 16),
          _buildModernButtons(context),
          const SizedBox(height: 16),
          _buildModernCards(context),
        ],
      ),
    );
  }

  Widget _buildModernButtons(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        _buildModernButton(context, 'AI Chat', Icons.chat, Colors.blue),
        _buildModernButton(context, 'Analytics', Icons.analytics, Colors.green),
        _buildModernButton(context, 'Reports', Icons.receipt, Colors.orange),
      ],
    );
  }

  Widget _buildModernButton(BuildContext context, String title, IconData icon, Color color) {
    return ElevatedButton(
      onPressed: () {
        Widget screen;
        switch (title) {
          case 'AI Chat':
            screen = const AIChatbotScreen();
            break;
          case 'Analytics':
            screen = const AdvancedAnalyticsScreen();
            break;
          case 'Reports':
            screen = const ReportsScreen();
            break;
          default:
            return;
        }
        Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
      },
      style: ElevatedButton.styleFrom(
        backgroundColor: color.withValues(alpha: 0.1),
        foregroundColor: color,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: color.withValues(alpha: 0.2)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
      child: Column(
        children: [
          Icon(icon, size: 24),
          const SizedBox(height: 4),
          Text(title, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildModernCards(BuildContext context) {
    return Column(
      children: [
        _buildModernCard(context, 'AI Insights', 'Real-time analytics', Icons.analytics, Colors.blue),
        _buildModernCard(context, 'Performance', 'Track progress', Icons.trending_up, Colors.green),
        _buildModernCard(context, 'Notifications', 'Stay updated', Icons.notifications, Colors.orange),
      ],
    );
  }

  Widget _buildModernCard(BuildContext context, String title, String description, IconData icon, Color color) {
    return InkWell(
      onTap: () {
        if (title == 'AI Insights') {
          Navigator.push(context, MaterialPageRoute(builder: (_) => const AdvancedAnalyticsScreen()));
        } else if (title == 'Performance') {
          Navigator.push(context, MaterialPageRoute(builder: (_) => const PerformanceScreen()));
        } else if (title == 'Notifications') {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No new notifications')));
        }
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.1)),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text(description, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AIChatbotWidget extends StatelessWidget {
  const AIChatbotWidget({super.key});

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
              const Icon(Icons.smart_toy, color: Colors.purple),
              const SizedBox(width: 8),
              Text(
                'AI Assistant',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildChatInterface(context),
        ],
      ),
    );
  }

  Widget _buildChatInterface(BuildContext context) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.grey.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Row(
            children: [
              Icon(Icons.chat, color: Colors.blue),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Ask me anything about HR policies, leave balance, or performance',
                  style: TextStyle(fontSize: 12),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        ElevatedButton(
          onPressed: () {
            Navigator.push(context, MaterialPageRoute(builder: (_) => const AIChatbotScreen()));
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.purple,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: const Text('Start Chat'),
        ),
      ],
    );
  }
}
