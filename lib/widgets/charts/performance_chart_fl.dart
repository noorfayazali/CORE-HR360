import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:hr360/services/ai_analytics_service.dart';

class PerformanceChartFL extends StatefulWidget {
  final double height;

  const PerformanceChartFL({
    super.key,
    this.height = 300,
  });

  @override
  State<PerformanceChartFL> createState() => _PerformanceChartFLState();
}

class _PerformanceChartFLState extends State<PerformanceChartFL> {
  final AIAnalyticsService _aiService = AIAnalyticsService();
  List<Map<String, dynamic>> _performanceData = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPerformanceData();
  }

  Future<void> _loadPerformanceData() async {
    try {
      final trends = await _aiService.analyzePerformanceTrends();
      setState(() {
        _performanceData = trends;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return _isLoading
        ? const Center(child: CircularProgressIndicator())
        : SizedBox(
            height: widget.height,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: 5,
                barGroups: _performanceData.asMap().entries.map((entry) {
                  final index = entry.key;
                  final data = entry.value;
                  return BarChartGroupData(
                    x: index,
                    barRods: [
                      BarChartRodData(
                        toY: data['averageScore'] as double,
                        color: _getColorForScore(data['averageScore'] as double),
                        width: 20,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ],
                  );
                }).toList(),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 40,
                      getTitlesWidget: (value, meta) {
                        return Text(
                          value.toStringAsFixed(1),
                          style: const TextStyle(fontSize: 12),
                        );
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 60,
                      getTitlesWidget: (value, meta) {
                        if (value.toInt() < _performanceData.length) {
                          return Transform.rotate(
                            angle: -45 * 3.14159 / 180,
                            child: Text(
                              _performanceData[value.toInt()]['department'] as String,
                              style: const TextStyle(fontSize: 10),
                            ),
                          );
                        }
                        return const Text('');
                      },
                    ),
                  ),
                  rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                gridData: FlGridData(show: true),
                borderData: FlBorderData(show: true),
              ),
            ),
          );
  }

  Color _getColorForScore(double score) {
    if (score >= 4.0) return Colors.green;
    if (score >= 3.0) return Colors.orange;
    return Colors.red;
  }
}
