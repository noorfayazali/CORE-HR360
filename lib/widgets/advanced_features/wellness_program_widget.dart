import 'package:flutter/material.dart';
import 'dart:math';

class WellnessProgramWidget extends StatefulWidget {
  const WellnessProgramWidget({super.key});

  @override
  State<WellnessProgramWidget> createState() => _WellnessProgramWidgetState();
}

class _WellnessProgramWidgetState extends State<WellnessProgramWidget> {
  String? _selectedMood;
  
  final List<Map<String, dynamic>> wellnessActivities = [
    {
      'title': 'Mindfulness Meditation',
      'description': '10-minute guided meditation session',
      'icon': Icons.self_improvement,
      'color': Colors.purple,
      'completed': false,
    },
    {
      'title': 'Step Challenge',
      'description': 'Walk 10,000 steps today',
      'icon': Icons.directions_walk,
      'color': Colors.green,
      'completed': true,
    },
    {
      'title': 'Hydration Reminder',
      'description': 'Drink 8 glasses of water',
      'icon': Icons.water_drop,
      'color': Colors.blue,
      'completed': false,
    },
    {
      'title': 'Stretch Break',
      'description': '5-minute desk stretches',
      'icon': Icons.accessibility,
      'color': Colors.orange,
      'completed': false,
    },
  ];

  final List<String> _tips = [
    'Take short breaks every hour to stretch and rest your eyes.',
    'Drink a glass of water before every meal.',
    'Practice deep breathing for 2 minutes when stressed.',
    'Go for a 15-minute walk after lunch.',
    'Avoid screens 1 hour before bedtime for better sleep.',
  ];

  String get _randomTip => _tips[Random().nextInt(_tips.length)];
  late String _currentTip;

  @override
  void initState() {
    super.initState();
    _currentTip = _randomTip;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Wellness Program'),
        backgroundColor: Colors.green,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildWellnessHeader(),
            const SizedBox(height: 24),
            _buildMoodTracker(),
            const SizedBox(height: 24),
            _buildProgressSection(),
            const SizedBox(height: 24),
            _buildActivitiesList(),
            const SizedBox(height: 24),
            _buildUpcomingEvents(),
            const SizedBox(height: 24),
            _buildWellnessTips(),
          ],
        ),
      ),
    );
  }

  Widget _buildWellnessHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.green, Colors.green.shade300],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.green.withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Your Wellness Journey',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Track your daily wellness activities',
            style: TextStyle(
              fontSize: 16,
              color: Colors.white70,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _buildStatCard('75%', 'Completed', Icons.check_circle),
              const SizedBox(width: 16),
              _buildStatCard('4', 'Activities', Icons.list),
            ],
          ),
        ],
      ),
    );
  }
  
  Widget _buildMoodTracker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'How are you feeling today?',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildMoodOption('Happy', '😊', Colors.green),
            _buildMoodOption('Neutral', '😐', Colors.orange),
            _buildMoodOption('Stressed', '😫', Colors.red),
          ],
        ),
      ],
    );
  }

  Widget _buildMoodOption(String val, String emoji, Color color) {
    final isSelected = _selectedMood == val;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedMood = val;
        });
        ScaffoldMessenger.of(context).showSnackBar(
           SnackBar(content: Text('Mood logged: $val')),
        );
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? color.withValues(alpha: 0.2) : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
             color: isSelected ? color : Colors.transparent, 
             width: 2
          ),
        ),
        child: Column(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 32)),
            const SizedBox(height: 4),
            Text(
              val,
              style: TextStyle(
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: isSelected ? color : Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(String value, String label, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icon, color: Colors.white, size: 24),
            const SizedBox(height: 4),
            Text(
              value,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: Colors.white70,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Weekly Progress',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          LinearProgressIndicator(
            value: 0.75,
            backgroundColor: Colors.grey[300],
            valueColor: const AlwaysStoppedAnimation<Color>(Colors.green),
          ),
          const SizedBox(height: 8),
          const Text(
            '3 of 4 activities completed this week',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActivitiesList() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Daily Activities',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        ...wellnessActivities.map((activity) => _buildActivityCard(activity)),
      ],
    );
  }
  
  Widget _buildUpcomingEvents() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Upcoming Events',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 140, 
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
               _buildEventCard('Yoga Session', 'Fri, 10 AM', Icons.self_improvement, Colors.purple),
               const SizedBox(width: 12),
               _buildEventCard('Health Checkup', 'Mon, 9 AM', Icons.medical_services, Colors.red),
               const SizedBox(width: 12),
               _buildEventCard('Team Hike', 'Sat, 7 AM', Icons.landscape, Colors.green),
            ],
          ),
        ),
      ],
    );
  }
  
  Widget _buildEventCard(String title, String time, IconData icon, Color color) {
    return Container(
      width: 140,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
           Icon(icon, color: color, size: 32),
           const Spacer(),
           Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
           const SizedBox(height: 4),
           Text(time, style: TextStyle(color: Colors.grey[700], fontSize: 14)),
        ],
      ),
    );
  }

  Widget _buildActivityCard(Map<String, dynamic> activity) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: activity['color'].withValues(alpha: 0.2),
          child: Icon(activity['icon'], color: activity['color']),
        ),
        title: Text(activity['title']),
        subtitle: Text(activity['description']),
        trailing: Checkbox(
          value: activity['completed'],
          activeColor: Colors.green,
          onChanged: (value) {
            setState(() {
              activity['completed'] = value;
            });
          },
        ),
      ),
    );
  }

  Widget _buildWellnessTips() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.blue[50],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.lightbulb, color: Colors.blue[700]),
              const SizedBox(width: 8),
              Text(
                'Wellness Tip',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue[700],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _currentTip,
            style: const TextStyle(fontSize: 14, height: 1.4),
          ),
        ],
      ),
    );
  }
}
