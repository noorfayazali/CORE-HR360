import 'package:flutter/material.dart';

class HelpSupportScreen extends StatelessWidget {
  const HelpSupportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Help & Support'),
        backgroundColor: Theme.of(context).primaryColor,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildSectionHeader('Frequently Asked Questions'),
          _buildFAQItem(
            'How do I add a new employee?',
            'Go to the Employees section and tap the + button to add a new employee.',
          ),
          _buildFAQItem(
            'How do I record attendance?',
            'Navigate to the Attendance section and mark employees as present or absent.',
          ),
          _buildFAQItem(
            'How do I process payroll?',
            'Go to the Payroll section, select an employee, and generate their payslip.',
          ),
          _buildFAQItem(
            'How do I manage leave requests?',
            'Check the Leaves section to approve or reject employee leave requests.',
          ),

          const SizedBox(height: 24),

          _buildSectionHeader('Contact Support'),
          _buildContactItem(
            'Email Support',
            'support@hr360.com',
            Icons.email,
            () => _launchEmail(),
          ),
          _buildContactItem(
            'Phone Support',
            '+1 (555) 123-4567',
            Icons.phone,
            () => _launchPhone(),
          ),
          _buildContactItem(
            'Live Chat',
            'Available 9 AM - 6 PM EST',
            Icons.chat,
            () => _startLiveChat(),
          ),

          const SizedBox(height: 24),

          _buildSectionHeader('User Guides'),
          _buildGuideItem(
            'Getting Started Guide',
            'Learn the basics of using HR360',
            Icons.book,
          ),
          _buildGuideItem(
            'Advanced Features',
            'Explore AI-powered features',
            Icons.smart_toy,
          ),
          _buildGuideItem(
            'Troubleshooting',
            'Common issues and solutions',
            Icons.build,
          ),

          const SizedBox(height: 24),

          _buildSectionHeader('Feedback'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Help us improve!',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Your feedback is valuable to us. Let us know how we can make HR360 better.',
                    style: TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => _sendFeedback(),
                    child: const Text('Send Feedback'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Colors.blue,
        ),
      ),
    );
  }

  Widget _buildFAQItem(String question, String answer) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ExpansionTile(
        title: Text(
          question,
          style: const TextStyle(fontWeight: FontWeight.w500),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(answer),
          ),
        ],
      ),
    );
  }

  Widget _buildContactItem(String title, String subtitle, IconData icon, VoidCallback onTap) {
    return Builder(
      builder: (context) => Card(
        margin: const EdgeInsets.only(bottom: 8),
        child: ListTile(
          leading: Icon(icon, color: Theme.of(context).primaryColor),
          title: Text(title),
          subtitle: Text(subtitle),
          trailing: const Icon(Icons.arrow_forward_ios, size: 16),
          onTap: onTap,
        ),
      ),
    );
  }

  Widget _buildGuideItem(String title, String subtitle, IconData icon) {
    return Builder(
      builder: (context) => Card(
        margin: const EdgeInsets.only(bottom: 8),
        child: ListTile(
          leading: Icon(icon, color: Theme.of(context).primaryColor),
          title: Text(title),
          subtitle: Text(subtitle),
          trailing: const Icon(Icons.arrow_forward_ios, size: 16),
          onTap: () => _openGuide(title),
        ),
      ),
    );
  }

  void _launchEmail() {
    // Implement email launch
    // Note: context is not available in this scope, would need to pass it or use a different approach
  }

  void _launchPhone() {
    // Implement phone call
    // Note: context is not available in this scope, would need to pass it or use a different approach
  }

  void _startLiveChat() {
    // Implement live chat
    // Note: context is not available in this scope, would need to pass it or use a different approach
  }

  void _openGuide(String guideTitle) {
    // Implement guide opening
    // Note: context is not available in this scope, would need to pass it or use a different approach
  }

  void _sendFeedback() {
    // Implement feedback sending
    // Note: context is not available in this scope, would need to pass it or use a different approach
  }
}
