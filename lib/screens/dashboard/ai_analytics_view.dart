import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/analytics_service.dart';
import '../../services/auth_service.dart';

class AIAnalyticsView extends StatefulWidget {
  const AIAnalyticsView({super.key});

  @override
  State<AIAnalyticsView> createState() => _AIAnalyticsViewState();
}

class _AIAnalyticsViewState extends State<AIAnalyticsView> {
  final AnalyticsService _analyticsService = AnalyticsService();
  RetentionRiskSummary? _riskSummary;
  List<RiskPrediction> _predictions = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final authService = Provider.of<AuthService>(context, listen: false);
      final tenantId = authService.currentUser?.tenantId;
      
      final summary = await _analyticsService.getRetentionRiskSummary(tenantId ?? '');
      final predictions = await _analyticsService.getRiskPredictions(tenantId ?? '');
      if (mounted) {
        setState(() {
          _riskSummary = summary;
          _predictions = predictions;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load analytics: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.analytics, color: Theme.of(context).primaryColor),
              const SizedBox(width: 8),
              const Text(
                'AI Analytics',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 24),
          _buildRiskSummaryCard(),
          const SizedBox(height: 32),
          const Text(
            'Risk Predictions',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          _buildPredictionsList(),
          const SizedBox(height: 80), // Bottom padding
        ],
      ),
    );
  }

  Widget _buildRiskSummaryCard() {
    if (_riskSummary == null) return const SizedBox();

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Employee Retention Risk',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildRiskCounter(_riskSummary!.high, 'High', Colors.red),
                _buildRiskCounter(_riskSummary!.medium, 'Medium', Colors.orange),
                _buildRiskCounter(_riskSummary!.low, 'Low', Colors.green),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRiskCounter(int count, String label, Color color) {
    return Column(
      children: [
        Text(
          count.toString(),
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            color: Colors.grey.shade600,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildPredictionsList() {
    if (_predictions.isEmpty) {
      return const Center(child: Text('No risk predictions available.'));
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _predictions.length,
      itemBuilder: (context, index) {
        return _buildPredictionCard(_predictions[index]);
      },
    );
  }

  Widget _buildPredictionCard(RiskPrediction prediction) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: prediction.riskColor.withValues(alpha: 0.1),
                  child: Text(
                    prediction.employeeName[0],
                    style: TextStyle(
                      color: prediction.riskColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        prediction.employeeName,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        '${prediction.riskScore.toInt()}% risk',
                        style: TextStyle(
                          color: prediction.riskColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
             Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: prediction.factors.map((factor) => 
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    children: [
                      Icon(Icons.circle, size: 6, color: Colors.grey.shade400),
                      const SizedBox(width: 8),
                      Text(
                        factor,
                        style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                      ),
                    ],
                  ),
                )
              ).toList(),
            ),
          ],
        ),
      ),
    );
  }
}
