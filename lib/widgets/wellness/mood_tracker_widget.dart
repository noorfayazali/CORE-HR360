import 'package:flutter/material.dart';

class MoodTrackerWidget extends StatelessWidget {
  final List<Map<String, dynamic>> moodHistory;
  final VoidCallback onMoodRecorded;

  const MoodTrackerWidget({
    super.key,
    required this.moodHistory,
    required this.onMoodRecorded,
  });

  @override
  Widget build(BuildContext context) {
    if (moodHistory.isEmpty) {
      return const Center(
        child: Text('No mood entries yet. Start tracking your mood!'),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: moodHistory.length,
      itemBuilder: (context, index) {
        final entry = moodHistory[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      _formatDate(entry['recorded_at']),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: _getMoodColor(entry['mood_score']).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _getMoodColor(entry['mood_score']),
                        ),
                      ),
                      child: Text(
                        entry['mood_label'].toString().toUpperCase(),
                        style: TextStyle(
                          color: _getMoodColor(entry['mood_score']),
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.sentiment_satisfied, size: 16),
                    const SizedBox(width: 4),
                    Text('Score: ${(entry['mood_score'] * 100).toStringAsFixed(0)}%'),
                    const SizedBox(width: 16),
                    const Icon(Icons.location_on, size: 16),
                    const SizedBox(width: 4),
                    Text(entry['location'] ?? 'Unknown'),
                  ],
                ),
                if (entry['factors'] != null) ...[
                  const SizedBox(height: 8),
                  const Text(
                    'Factors:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 8,
                    children: _parseFactors(entry['factors'])
                        .map((factor) => Chip(
                              label: Text(factor),
                              backgroundColor: Colors.grey.withValues(alpha: 0.1),
                            ))
                        .toList(),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  List<String> _parseFactors(String? factorsJson) {
    if (factorsJson == null || factorsJson.isEmpty) return [];

    try {
      // Assuming factors are stored as JSON array
      final factors = factorsJson.replaceAll('[', '').replaceAll(']', '').replaceAll('"', '').split(',');
      return factors.map((f) => f.trim()).where((f) => f.isNotEmpty).toList();
    } catch (e) {
      return [factorsJson];
    }
  }

  String _formatDate(String dateString) {
    try {
      final date = DateTime.parse(dateString);
      final now = DateTime.now();
      final difference = now.difference(date);

      if (difference.inDays == 0) {
        return 'Today ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
      } else if (difference.inDays == 1) {
        return 'Yesterday ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
      } else if (difference.inDays < 7) {
        return '${difference.inDays} days ago';
      } else {
        return '${date.day}/${date.month}/${date.year}';
      }
    } catch (e) {
      return dateString;
    }
  }

  Color _getMoodColor(double score) {
    if (score >= 0.8) return Colors.green;
    if (score >= 0.6) return Colors.lightGreen;
    if (score >= 0.4) return Colors.orange;
    if (score >= 0.2) return Colors.deepOrange;
    return Colors.red;
  }
}
