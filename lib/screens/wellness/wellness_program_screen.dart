 import 'package:flutter/material.dart';
import 'package:hr360/services/wellness_service.dart';
import 'package:hr360/widgets/common/error_display.dart';
import 'package:hr360/widgets/wellness/wellness_challenge_card.dart';
import 'package:hr360/widgets/wellness/wellness_progress_card.dart';
import 'package:hr360/widgets/wellness/wellness_stats_card.dart';

class WellnessProgramScreen extends StatefulWidget {
  const WellnessProgramScreen({super.key});

  @override
  State<WellnessProgramScreen> createState() => _WellnessProgramScreenState();
}

class _WellnessProgramScreenState extends State<WellnessProgramScreen>
    with TickerProviderStateMixin {
  final WellnessService _wellnessService = WellnessService();
  late TabController _tabController;

  List<Map<String, dynamic>> _challenges = [];
  List<Map<String, dynamic>> _userProgress = [];
  Map<String, dynamic> _wellnessStats = {};
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      await _wellnessService.initialize();

      // Load challenges
      _challenges = await _wellnessService.getActiveChallenges();

      // Load user progress
      _userProgress = await _wellnessService.getUserProgress('current_employee');

      // Load wellness stats
      _wellnessStats = await _wellnessService.getWellnessStats('current_employee');

      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Wellness Programs'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Overview', icon: Icon(Icons.dashboard)),
            Tab(text: 'Challenges', icon: Icon(Icons.flag)),
            Tab(text: 'Progress', icon: Icon(Icons.trending_up)),
            Tab(text: 'Resources', icon: Icon(Icons.library_books)),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? ErrorDisplay(
                  error: _error!,
                  onRetry: _loadData,
                )
              : TabBarView(
                  controller: _tabController,
                  children: [
                    _buildOverviewTab(),
                    _buildChallengesTab(),
                    _buildProgressTab(),
                    _buildResourcesTab(),
                  ],
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showJoinChallengeDialog,
        tooltip: 'Join Challenge',
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildOverviewTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          WellnessStatsCard(stats: _wellnessStats),
          const SizedBox(height: 16),
          _buildQuickActions(),
          const SizedBox(height: 16),
          _buildUpcomingChallenges(),
        ],
      ),
    );
  }

  Widget _buildQuickActions() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Quick Actions',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildActionButton(
                    'Log Activity',
                    Icons.fitness_center,
                    Colors.blue,
                    _logActivity,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildActionButton(
                    'Record Mood',
                    Icons.mood,
                    Colors.green,
                    _recordMood,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _buildActionButton(
                    'Set Goal',
                    Icons.flag,
                    Colors.orange,
                    _setGoal,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildActionButton(
                    'View Stats',
                    Icons.bar_chart,
                    Colors.purple,
                    _viewStats,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton(String title, IconData icon, Color color, VoidCallback onPressed) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: color.withValues(alpha: 0.1),
        foregroundColor: color,
        padding: const EdgeInsets.symmetric(vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
      child: Column(
        children: [
          Icon(icon, size: 24),
          const SizedBox(height: 4),
          Text(
            title,
            style: const TextStyle(fontSize: 12),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildUpcomingChallenges() {
    final upcomingChallenges = _challenges.where((challenge) {
      final startDate = DateTime.parse(challenge['start_date']);
      return startDate.isAfter(DateTime.now());
    }).take(3).toList();

    if (upcomingChallenges.isEmpty) {
      return const SizedBox.shrink();
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Upcoming Challenges',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            ...upcomingChallenges.map((challenge) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Icon(Icons.event, color: Theme.of(context).primaryColor),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          challenge['title'],
                          style: const TextStyle(fontWeight: FontWeight.w500),
                        ),
                      ),
                      Text(
                        _formatDate(challenge['start_date']),
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                )),
          ],
        ),
      ),
    );
  }

  Widget _buildChallengesTab() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _challenges.length,
      itemBuilder: (context, index) {
        final challenge = _challenges[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: WellnessChallengeCard(
            challenge: challenge,
            onJoin: () => _joinChallenge(challenge['id']),
            onViewDetails: () => _viewChallengeDetails(challenge),
          ),
        );
      },
    );
  }

  Widget _buildProgressTab() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _userProgress.length,
      itemBuilder: (context, index) {
        final progress = _userProgress[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: WellnessProgressCard(
            progress: progress,
            onUpdate: () => _updateProgress(progress['id']),
          ),
        );
      },
    );
  }

  Widget _buildResourcesTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Wellness Resources',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          _buildResourceCategory('Mental Health', [
            {'title': 'Stress Management Guide', 'type': 'article'},
            {'title': 'Mindfulness Meditation', 'type': 'video'},
            {'title': 'Work-Life Balance Tips', 'type': 'article'},
          ]),
          const SizedBox(height: 16),
          _buildResourceCategory('Physical Health', [
            {'title': 'Office Ergonomics', 'type': 'guide'},
            {'title': 'Healthy Eating at Work', 'type': 'article'},
            {'title': 'Desk Exercises', 'type': 'video'},
          ]),
          const SizedBox(height: 16),
          _buildResourceCategory('Professional Development', [
            {'title': 'Time Management Skills', 'type': 'course'},
            {'title': 'Communication Training', 'type': 'video'},
            {'title': 'Leadership Development', 'type': 'article'},
          ]),
        ],
      ),
    );
  }

  Widget _buildResourceCategory(String category, List<Map<String, dynamic>> resources) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              category,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            ...resources.map((resource) => ListTile(
                  leading: Icon(
                    _getResourceIcon(resource['type']),
                    color: Theme.of(context).primaryColor,
                  ),
                  title: Text(resource['title']),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () => _openResource(resource),
                )),
          ],
        ),
      ),
    );
  }

  IconData _getResourceIcon(String type) {
    switch (type) {
      case 'article':
        return Icons.article;
      case 'video':
        return Icons.video_library;
      case 'guide':
        return Icons.book;
      case 'course':
        return Icons.school;
      default:
        return Icons.link;
    }
  }

  String _formatDate(String dateString) {
    final date = DateTime.parse(dateString);
    final now = DateTime.now();
    final difference = date.difference(now).inDays;

    if (difference == 0) {
      return 'Today';
    } else if (difference == 1) {
      return 'Tomorrow';
    } else if (difference < 7) {
      return 'In $difference days';
    } else {
      return '${date.month}/${date.day}';
    }
  }

  // Action handlers
  void _logActivity() {
    // Navigate to activity logging screen
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Activity logging feature coming soon!')),
    );
  }

  void _recordMood() {
    // Navigate to mood recording screen
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Mood recording feature coming soon!')),
    );
  }

  void _setGoal() {
    // Navigate to goal setting screen
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Goal setting feature coming soon!')),
    );
  }

  void _viewStats() {
    // Navigate to detailed stats screen
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Detailed stats feature coming soon!')),
    );
  }

  Future<void> _joinChallenge(String challengeId) async {
    try {
      await _wellnessService.joinChallenge('current_employee', challengeId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Successfully joined challenge!')),
        );
        _loadData(); // Refresh data
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to join challenge: $e')),
        );
      }
    }
  }

  void _viewChallengeDetails(Map<String, dynamic> challenge) {
    // Navigate to challenge details screen
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Challenge details for: ${challenge['title']}')),
    );
  }

  Future<void> _updateProgress(String progressId) async {
    // Navigate to progress update screen
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Progress update feature coming soon!')),
      );
    }
  }

  void _openResource(Map<String, dynamic> resource) {
    // Open resource (could be web link, internal content, etc.)
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Opening: ${resource['title']}')),
    );
  }

  void _showJoinChallengeDialog() {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Join a Challenge'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: _challenges.length,
            itemBuilder: (context, index) {
              final challenge = _challenges[index];
              return ListTile(
                title: Text(challenge['title']),
                subtitle: Text(challenge['description']),
                onTap: () {
                  Navigator.of(dialogContext).pop();
                  _joinChallenge(challenge['id']);
                },
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }
}
