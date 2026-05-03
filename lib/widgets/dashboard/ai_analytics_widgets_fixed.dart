import 'package:flutter/material.dart';
import 'package:hr360/widgets/dashboard/advanced_charts_fixed.dart';
import 'package:provider/provider.dart';
import 'package:hr360/services/auth_service.dart';
import 'package:hr360/services/ai_analytics_service.dart';
import 'package:hr360/models/user.dart';
import 'package:hr360/widgets/dashboard/ai_analytics_widgets.dart';
import 'package:hr360/widgets/dashboard/real_time_updates.dart';
import 'package:shimmer/shimmer.dart';

class EnhancedDashboardScreen extends StatefulWidget {
  const EnhancedDashboardScreen({super.key});

  @override
  State<EnhancedDashboardScreen> createState() =>
      _EnhancedDashboardScreenState();
}

class _EnhancedDashboardScreenState extends State<EnhancedDashboardScreen> {
  late final AIAnalyticsService _aiAnalytics;
  bool _isLoading = true;
  Map<String, dynamic>? _aiInsights;
  Map<String, dynamic>? _retentionData;

  @override
  void initState() {
    super.initState();
    _initializeServices();
    _loadDashboardData();
  }

  Future<void> _initializeServices() async {
    _aiAnalytics = AIAnalyticsService();
  }

  Future<void> _loadDashboardData() async {
    try {
      setState(() => _isLoading = true);

      final insights = await _aiAnalytics.predictHiringNeeds('Engineering');

      setState(() {
        _aiInsights = insights;
        _retentionData = {
          'predictions': [
            {
              'employee': 'John Doe',
              'probability': 0.82,
              'risk': 'high',
              'reasons': ['Low engagement', 'High workload']
            }
          ]
        };
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthService>(
      builder: (context, authService, child) {
        final user = authService.currentUser!;

        return Scaffold(
          body: _isLoading
              ? Center(child: DashboardLoadingShimmer())
              : RefreshIndicator(
                  onRefresh: _loadDashboardData,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildWelcomeSection(context, user),
                        const SizedBox(height: 24),
                        _buildAIInsightsSection(),
                        const SizedBox(height: 24),
                        _buildAdvancedStatsCards(),
                        const SizedBox(height: 24),
                        _buildRealTimeUpdates(),
                        const SizedBox(height: 24),
                        _buildAIAnalyticsSection(),
                        const SizedBox(height: 24),
                        _buildPerformanceTrends(),
                        const SizedBox(height: 24),
                        _buildQuickActionsGrid(),
                        const SizedBox(height: 24),
                        _buildAIChatbotWidget(),
                        const SizedBox(height: 24),
                        _buildPredictionsList(),
                      ],
                    ),
                  ),
                ),
        );
      },
    );
  }

  Widget _buildWelcomeSection(BuildContext context, User user) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Theme.of(context).primaryColor,
            Theme.of(context).primaryColor.withValues(alpha:0.7),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        'Welcome back, ${user.firstName}!',
        style: const TextStyle(color: Colors.white, fontSize: 22),
      ),
    );
  }

  Widget _buildAIInsightsSection() {
    if (_aiInsights == null) return const SizedBox();
    return Card(
      child: ListTile(
        leading: const Icon(Icons.psychology, color: Colors.purple),
        title: const Text('AI Insights'),
        subtitle: Text("Predicted Need: ${_aiInsights!['predictedNeed']}"),
      ),
    );
  }

  Widget _buildAdvancedStatsCards() {
    return Row(
      children: const [
        Expanded(child: Card(child: ListTile(title: Text('Employee Satisfaction: 92%')))),
        Expanded(child: Card(child: ListTile(title: Text('Retention Risk: Medium')))),
      ],
    );
  }

  Widget _buildRealTimeUpdates() => const RealTimeUpdatesWidget();
  Widget _buildAIAnalyticsSection() => const AIAnalyticsWidgets();
  Widget _buildPerformanceTrends() => const AdvancedChartsSection();

  Widget _buildQuickActionsGrid() {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 4,
      children: const [
        Icon(Icons.chat),
        Icon(Icons.analytics),
        Icon(Icons.receipt),
        Icon(Icons.settings),
      ],
    );
  }

  Widget _buildAIChatbotWidget() {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.smart_toy, color: Colors.purple),
        title: const Text('AI Assistant'),
        subtitle: const Text('Chat with your AI assistant here'),
      ),
    );
  }

  Widget _buildPredictionsList() {
    if (_retentionData == null) return const SizedBox();

    final predictions =
        _retentionData!['predictions'] as List<Map<String, dynamic>>;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Risk Predictions', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        ...predictions.map((prediction) => _buildPredictionCard(prediction)),
      ],
    );
  }

  Widget _buildPredictionCard(Map<String, dynamic> prediction) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: prediction['risk'] == 'high'
              ? Colors.red.withValues(alpha:0.2)
              : Colors.orange.withValues(alpha:0.2),
          child: Icon(
            prediction['risk'] == 'high' ? Icons.warning : Icons.info,
            color: prediction['risk'] == 'high' ? Colors.red : Colors.orange,
          ),
        ),
        title: Text(prediction['employee']),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${(prediction['probability'] * 100).toStringAsFixed(0)}% risk'),
            ...prediction['reasons'].map<Widget>((reason) => Text('• $reason')).toList(),
          ],
        ),
      ),
    );
  }
}

class DashboardLoadingShimmer extends StatelessWidget {
  const DashboardLoadingShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: Colors.grey[300]!,
      highlightColor: Colors.grey[100]!,
      child: Container(
        height: 150,
        width: double.infinity,
        color: Colors.grey[300],
      ),
    );
  }
}
