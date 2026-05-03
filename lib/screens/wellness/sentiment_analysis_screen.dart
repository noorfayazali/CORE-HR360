import 'package:flutter/material.dart';
import 'package:hr360/services/sentiment_analysis_service.dart';
import 'package:hr360/widgets/common/error_display.dart';
import 'package:hr360/widgets/wellness/mood_tracker_widget.dart';
import 'package:hr360/widgets/wellness/sentiment_chart_widget.dart';

class SentimentAnalysisScreen extends StatefulWidget {
  const SentimentAnalysisScreen({super.key});

  @override
  State<SentimentAnalysisScreen> createState() =>
      _SentimentAnalysisScreenState();
}

class _SentimentAnalysisScreenState extends State<SentimentAnalysisScreen>
    with TickerProviderStateMixin {
  final SentimentAnalysisService _sentimentService = SentimentAnalysisService();
  late TabController _tabController;

  Map<String, dynamic> _analytics = {};
  List<Map<String, dynamic>> _moodHistory = [];
  List<Map<String, dynamic>> _sentimentData = [];
  bool _isLoading = true;
  String? _error;
  String? _snackBarMessage;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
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
      await _sentimentService.initialize();

      // Load analytics
      _analytics = await _sentimentService
          .getEmployeeSentimentAnalytics('current_employee');

      // Load mood history
      _moodHistory = await _sentimentService.getMoodHistory('current_employee');

      // Load sentiment data (mock for now)
      _sentimentData = [
        {
          'analyzed_at': DateTime.now()
              .subtract(const Duration(days: 6))
              .toIso8601String(),
          'sentiment_score': 0.8,
          'sentiment_label': 'positive',
        },
        {
          'analyzed_at': DateTime.now()
              .subtract(const Duration(days: 5))
              .toIso8601String(),
          'sentiment_score': 0.6,
          'sentiment_label': 'positive',
        },
        {
          'analyzed_at': DateTime.now()
              .subtract(const Duration(days: 4))
              .toIso8601String(),
          'sentiment_score': 0.4,
          'sentiment_label': 'neutral',
        },
        {
          'analyzed_at': DateTime.now()
              .subtract(const Duration(days: 3))
              .toIso8601String(),
          'sentiment_score': 0.3,
          'sentiment_label': 'negative',
        },
        {
          'analyzed_at': DateTime.now()
              .subtract(const Duration(days: 2))
              .toIso8601String(),
          'sentiment_score': 0.7,
          'sentiment_label': 'positive',
        },
        {
          'analyzed_at': DateTime.now()
              .subtract(const Duration(days: 1))
              .toIso8601String(),
          'sentiment_score': 0.5,
          'sentiment_label': 'neutral',
        },
      ];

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
    if (_snackBarMessage != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_snackBarMessage!)),
        );
        setState(() => _snackBarMessage = null);
      });
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sentiment Analysis'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Overview', icon: Icon(Icons.analytics)),
            Tab(text: 'Mood Tracker', icon: Icon(Icons.mood)),
            Tab(text: 'Text Analysis', icon: Icon(Icons.text_fields)),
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
                    _buildMoodTrackerTab(),
                    _buildTextAnalysisTab(),
                  ],
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showMoodEntryDialog,
        tooltip: 'Record Mood',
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
          _buildSentimentSummary(),
          const SizedBox(height: 16),
          SentimentChartWidget(sentimentData: _sentimentData),
          const SizedBox(height: 16),
          _buildInsightsSection(),
        ],
      ),
    );
  }

  Widget _buildSentimentSummary() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Sentiment Summary',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildMetricCard(
                    'Average Sentiment',
                    '${_analytics['average_sentiment'] ?? '0.0'}',
                    Icons.sentiment_satisfied,
                    Colors.blue,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildMetricCard(
                    'Total Analyses',
                    '${_analytics['total_analyses'] ?? 0}',
                    Icons.analytics,
                    Colors.green,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _buildMetricCard(
                    'Dominant Mood',
                    '${_analytics['dominant_sentiment'] ?? 'neutral'}',
                    Icons.mood,
                    Colors.orange,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildMetricCard(
                    'Positive %',
                    '${(_analytics['sentiment_distribution'] as Map?)?['positive'] ?? 0}%',
                    Icons.thumb_up,
                    Colors.green,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricCard(
      String title, String value, IconData icon, Color color) {
    return Card(
      color: color.withValues(alpha: 0.1),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 4),
            Text(
              value,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              title,
              style: TextStyle(
                fontSize: 12,
                color: color.withValues(alpha: 0.8),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInsightsSection() {
    final insights = _analytics['insights'] as List<dynamic>? ?? [];

    if (insights.isEmpty) {
      return const SizedBox.shrink();
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.lightbulb, color: Colors.amber),
                SizedBox(width: 8),
                Text(
                  'AI Insights',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...insights.map((insight) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('• ', style: TextStyle(fontSize: 16)),
                      Expanded(
                        child: Text(
                          insight.toString(),
                          style: const TextStyle(fontSize: 14),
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

  Widget _buildMoodTrackerTab() {
    return MoodTrackerWidget(
      moodHistory: _moodHistory,
      onMoodRecorded: _loadData,
    );
  }

  Widget _buildTextAnalysisTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Text Sentiment Analysis',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            maxLines: 4,
            decoration: const InputDecoration(
              hintText: 'Enter text to analyze sentiment...',
              border: OutlineInputBorder(),
            ),
            onSubmitted: _analyzeText,
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () => _analyzeText(''),
            icon: const Icon(Icons.analytics),
            label: const Text('Analyze Sentiment'),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(double.infinity, 48),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Recent Analyses',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          // Mock recent analyses
          _buildRecentAnalysisItem(
              'Great work on the project!', 0.85, 'positive'),
          _buildRecentAnalysisItem(
              'Need to improve communication', 0.35, 'negative'),
          _buildRecentAnalysisItem('Meeting went okay', 0.55, 'neutral'),
        ],
      ),
    );
  }

  Widget _buildRecentAnalysisItem(String text, double score, String label) {
    Color color;
    switch (label) {
      case 'positive':
        color = Colors.green;
        break;
      case 'negative':
        color = Colors.red;
        break;
      default:
        color = Colors.grey;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '"$text"',
              style: const TextStyle(fontStyle: FontStyle.italic),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Text(
                  'Score: ${(score * 100).toStringAsFixed(0)}%',
                  style: TextStyle(color: color, fontWeight: FontWeight.bold),
                ),
                const SizedBox(width: 8),
                Text(
                  label.toUpperCase(),
                  style: TextStyle(
                    color: color,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _analyzeText(String text) async {
    if (text.isEmpty) return;

    try {
      final result = await _sentimentService.analyzeTextSentiment(
          text, 'current_employee');
      if (mounted) {
        setState(() => _snackBarMessage = 'Sentiment: ${result['sentiment_label']} (${(result['sentiment_score'] * 100).toStringAsFixed(0)}%)');
        _loadData(); // Refresh data
      }
    } catch (e) {
      if (mounted) {
        setState(() => _snackBarMessage = 'Analysis failed: $e');
      }
    }
  }

  void _showMoodEntryDialog() {
    double moodScore = 0.5;
    final factorsController = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setState) => AlertDialog(
          title: const Text('Record Mood'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('How are you feeling?'),
              Slider(
                value: moodScore,
                onChanged: (value) => setState(() => moodScore = value),
                min: 0,
                max: 1,
                divisions: 10,
                label: '${(moodScore * 100).toInt()}%',
              ),
              TextField(
                controller: factorsController,
                decoration: const InputDecoration(
                  hintText: 'What factors influenced your mood?',
                ),
                maxLines: 2,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final currentContext = dialogContext;
                try {
                  await _sentimentService.recordMoodManually(
                    'current_employee',
                    moodScore,
                    factorsController.text
                        .split(',')
                        .map((s) => s.trim())
                        .toList(),
                  );
                  if (mounted) {
                    setState(() => _snackBarMessage = 'Mood recorded successfully');
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      Navigator.of(currentContext).pop();
                    });
                    _loadData();
                  }
                } catch (e) {
                  if (mounted) {
                    setState(() => _snackBarMessage = 'Failed to record mood: $e');
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      Navigator.of(currentContext).pop();
                    });
                  }
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }
}
