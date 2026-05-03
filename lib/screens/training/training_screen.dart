import 'package:flutter/material.dart';

class TrainingScreen extends StatelessWidget {
  const TrainingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Training & Development'),
      ),
      body: ListView(
        children: [
          _buildTrainingCard(
            context,
            'Leadership Skills',
            'Develop essential leadership skills for team management',
            '8 hours',
            'John Doe',
            Colors.blue,
          ),
          _buildTrainingCard(
            context,
            'Technical Skills',
            'Advanced programming techniques',
            '12 hours',
            'Jane Smith',
            Colors.green,
          ),
          _buildTrainingCard(
            context,
            'Communication',
            'Effective communication strategies',
            '4 hours',
            'Mike Johnson',
            Colors.purple,
          ),
        ],
      ),
    );
  }

  Widget _buildTrainingCard(BuildContext context, String title, String description, String duration, String instructor, Color color) {
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(description),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.timer, color: color, size: 16),
                const SizedBox(width: 4),
                Text(duration),
                const SizedBox(width: 16),
                Icon(Icons.person, color: color, size: 16),
                const SizedBox(width: 4),
                Text(instructor),
              ],
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Enrolled in $title')),
                );
              },
              child: const Text('Enroll Now'),
            ),
          ],
        ),
      ),
    );
  }
}
