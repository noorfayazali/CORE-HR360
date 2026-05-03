import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:hr360/services/adaptive_learning_service.dart';
import 'package:hr360/widgets/common/error_display.dart';
import 'package:hr360/widgets/learning/learning_path_card.dart';
import 'package:hr360/widgets/learning/learning_module_card.dart';
import 'package:hr360/widgets/learning/learning_analytics_widget.dart';
import 'package:hr360/widgets/learning/learning_recommendations_widget.dart';

class AdaptiveLearningScreen extends StatefulWidget {
  const AdaptiveLearningScreen({super.key});

  @override
  State<AdaptiveLearningScreen> createState() => _AdaptiveLearningScreenState();
}

class _AdaptiveLearningScreenState extends State<AdaptiveLearningScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late AdaptiveLearningService _adaptiveLearningService;
  bool _isLoading = true;
  String? _error;
  List<Map<String, dynamic>> _learningPaths = [];
  Map<String, dynamic>? _analytics;
  List<Map<String, dynamic>> _recommendations = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _adaptiveLearningService = context.read<AdaptiveLearningService>();
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      // Load learning paths
      final paths =
          await _adaptiveLearningService.getLearningPaths('current_employee');
      _learningPaths = paths;

      // Load analytics
      _analytics = await _adaptiveLearningService
          .getLearningAnalytics('current_employee');

      // Load recommendations
      _recommendations = await _adaptiveLearningService
          .getRecommendedContent('current_employee');

      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _createLearningPath() async {
    try {
      await _adaptiveLearningService
          .createPersonalizedLearningPath('current_employee');
      await _loadData(); // Refresh data
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Learning path created successfully!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to create learning path: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              Text(
                'Loading learning data...',
                style: Theme.of(context).textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    if (_error != null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Adaptive Learning'),
        ),
        body: ErrorDisplay(
          error: _error!,
          onRetry: _loadData,
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Adaptive Learning'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Learning Paths'),
            Tab(text: 'Analytics'),
            Tab(text: 'Recommendations'),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadData,
          ),
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _createLearningPath,
            tooltip: 'Create Learning Path',
          ),
        ],
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildLearningPathsTab(),
          _buildAnalyticsTab(),
          _buildRecommendationsTab(),
        ],
      ),
    );
  }

  Widget _buildLearningPathsTab() {
    if (_learningPaths.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.school_outlined,
              size: 64,
              color: Colors.grey,
            ),
            const SizedBox(height: 16),
            const Text(
              'No learning paths yet',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w500,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Create your first personalized learning path',
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _createLearningPath,
              icon: const Icon(Icons.add),
              label: const Text('Create Learning Path'),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _learningPaths.length,
      itemBuilder: (context, index) {
        final path = _learningPaths[index];
        return LearningPathCard(
          learningPath: path,
          onTap: () => _showLearningPathDetails(path),
        );
      },
    );
  }

  Widget _buildAnalyticsTab() {
    if (_analytics == null) {
      return const Center(
        child: Text('No analytics data available'),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: LearningAnalyticsWidget(analytics: _analytics!),
    );
  }

  Widget _buildRecommendationsTab() {
    if (_recommendations.isEmpty) {
      return const Center(
        child: Text('No recommendations available'),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _recommendations.length,
      itemBuilder: (context, index) {
        final recommendation = _recommendations[index];
        return LearningRecommendationsWidget(recommendation: recommendation);
      },
    );
  }

  void _showLearningPathDetails(Map<String, dynamic> path) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        builder: (context, scrollController) => LearningPathDetailsSheet(
          learningPath: path,
          scrollController: scrollController,
          onRefresh: _loadData,
        ),
      ),
    );
  }
}

class LearningPathDetailsSheet extends StatefulWidget {
  final Map<String, dynamic> learningPath;
  final ScrollController scrollController;
  final VoidCallback? onRefresh;

  const LearningPathDetailsSheet({
    super.key,
    required this.learningPath,
    required this.scrollController,
    this.onRefresh,
  });

  @override
  State<LearningPathDetailsSheet> createState() =>
      _LearningPathDetailsSheetState();
}

class _LearningPathDetailsSheetState extends State<LearningPathDetailsSheet> {
  late AdaptiveLearningService _adaptiveLearningService;

  @override
  void initState() {
    super.initState();
    _adaptiveLearningService = context.read<AdaptiveLearningService>();
  }

  @override
  Widget build(BuildContext context) {
    final modules = widget.learningPath['modules'] as List<dynamic>? ?? [];

    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.learningPath['title'] ?? 'Learning Path',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            widget.learningPath['description'] ?? '',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _buildInfoChip(
                Icons.access_time,
                '${widget.learningPath['estimated_duration'] ?? 0} min',
              ),
              const SizedBox(width: 8),
              _buildInfoChip(
                Icons.trending_up,
                widget.learningPath['difficulty_level'] ?? 'Beginner',
              ),
              const SizedBox(width: 8),
              _buildInfoChip(
                Icons.check_circle,
                '${(widget.learningPath['progress_percentage'] ?? 0).toStringAsFixed(0)}%',
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Modules',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView.builder(
              controller: widget.scrollController,
              itemCount: modules.length,
              itemBuilder: (context, index) {
                final module = modules[index] as Map<String, dynamic>;
                return LearningModuleCard(
                  module: module,
                  onTap: () => _showModuleDetails(context, module),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.blue.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: Colors.blue),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: Colors.blue,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  void _showModuleDetails(BuildContext context, Map<String, dynamic> module) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(module['title'] ?? 'Module'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Type: ${module['content_type'] ?? 'Unknown'}'),
            Text('Difficulty: ${module['difficulty'] ?? 0}'),
            Text('Estimated Time: ${module['duration'] ?? 0} min'),
            if (module['prerequisites'] != null &&
                module['prerequisites'].isNotEmpty)
              Text('Prerequisites: ${module['prerequisites']}'),
            Text('Status: ${module['status'] ?? 'Not Started'}'),
            if (module['score'] != null && module['score'] > 0)
              Text('Score: ${module['score']}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
          if (module['status'] != 'completed')
            ElevatedButton(
              onPressed: () async {
                // Implement module completion logic
                try {
                  await _adaptiveLearningService.completeModule(
                      module['module_id'], 'current_employee');
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text('Module completed successfully!')),
                    );
                    Navigator.of(context).pop();
                    // Refresh the parent screen data
                    widget.onRefresh?.call();
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Error completing module: $e')),
                    );
                  }
                }
              },
              child: const Text('Start Module'),
            ),
        ],
      ),
    );
  }
}
