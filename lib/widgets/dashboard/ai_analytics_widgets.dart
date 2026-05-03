import 'package:flutter/material.dart';

class AIAnalyticsWidgets extends StatefulWidget {
  const AIAnalyticsWidgets({super.key});

  @override
  State<AIAnalyticsWidgets> createState() => _AIAnalyticsWidgetsState();
}

class _AIAnalyticsWidgetsState extends State<AIAnalyticsWidgets> {
  Map<String, dynamic>? _retentionData;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadRetentionData();
  }

  Future<void> _loadRetentionData() async {
    try {
      // Mock data for demo
      setState(() {
        _retentionData = {
          'highRisk': 3,
          'mediumRisk': 8,
          'lowRisk': 45,
          'predictions': [
            {
              'employee': 'John Doe',
              'risk': 'high',
              'probability': 0.85,
              'reasons': ['Recent performance drop', 'High absenteeism']
            },
            {
              'employee': 'Jane Smith',
              'risk': 'medium',
              'probability': 0.65,
              'reasons': ['Salary below market rate', '2+ years tenure']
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
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Container(
      padding: const EdgeInsets.all(20),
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
          Row(
            children: [
              const Icon(Icons.analytics, color: Colors.purple),
              const SizedBox(width: 8),
              Text(
                'AI Analytics',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildRetentionRiskWidget(),
          const SizedBox(height: 16),
          _buildPredictionsList(),
        ],
      ),
    );
  }

  Widget _buildRetentionRiskWidget() {
    if (_retentionData == null) return const SizedBox();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Employee Retention Risk',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildRiskIndicator(
                  'High', _retentionData!['highRisk'], Colors.red),
              _buildRiskIndicator(
                  'Medium', _retentionData!['mediumRisk'], Colors.orange),
              _buildRiskIndicator(
                  'Low', _retentionData!['lowRisk'], Colors.green),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRiskIndicator(String label, int count, Color color) {
    return Column(
      children: [
        Text(
          count.toString(),
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: Colors.grey,
          ),
        ),
      ],
    );
  }

  Widget _buildPredictionsList() {
    if (_retentionData == null) return const SizedBox();

    final predictions =
        _retentionData!['predictions'] as List<Map<String, dynamic>>;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Risk Predictions',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        ...predictions.map((prediction) => _buildPredictionCard(prediction)),
      ],
    );
  }

  Widget _buildPredictionCard(Map<String, dynamic> prediction) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: prediction['risk'] == 'high'
                      ? Colors.red.withValues(alpha: 0.2)
                      : Colors.orange.withValues(alpha: 0.2),
                  child: Icon(
                    prediction['risk'] == 'high' ? Icons.warning : Icons.info,
                    size: 16,
                    color: prediction['risk'] == 'high'
                        ? Colors.red
                        : Colors.orange,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        prediction['employee'],
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        '${(prediction['probability'] * 100).toStringAsFixed(0)}% risk',
                        style: TextStyle(
                          color: prediction['risk'] == 'high'
                              ? Colors.red
                              : Colors.orange,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ...prediction['reasons']
                .map<Widget>((reason) => Padding(
                      padding: const EdgeInsets.only(left: 40),
                      child: Text(
                        '• $reason',
                        style:
                            const TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ))
                .toList(),
          ],
        ),
      ),
    );
  }
}
