import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:hr360/services/ai_analytics_service.dart';

class PerformanceChart extends StatefulWidget {
  final double height;
  final bool animate;

  const PerformanceChart({
    super.key,
    this.height = 200,
    this.animate = true,
  });

  @override
  State<PerformanceChart> createState() => _PerformanceChartState();
}

class _PerformanceChartState extends State<PerformanceChart> {
  final AIAnalyticsService _aiService = AIAnalyticsService();
  List<BarChartGroupData>? _chartData;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPerformanceData();
  }

  Future<void> _loadPerformanceData() async {
    try {
      final trends = await _aiService.analyzePerformanceTrends();

      final data = trends
          .map((trend) {
            final score = trend['averageScore'] as double;
            
            return BarChartGroupData(
              x: trends.indexOf(trend),
              barRods: [
                BarChartRodData(
                  toY: score,
                  color: score >= 4.0
                      ? Colors.green
                      : score >= 3.0
                          ? Colors.orange
                          : Colors.red,
                  width: 20,
                  borderRadius: BorderRadius.circular(4),
                ),
              ],
              showingTooltipIndicators: [0],
            );
          })
          .toList();

      setState(() {
        _chartData = data;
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
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_chartData == null || _chartData!.isEmpty) {
      return const Center(child: Text('No data available'));
    }

    return SizedBox(
      height: widget.height,
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: 5,
          barGroups: _chartData!,
          titlesData: FlTitlesData(
            show: true,
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  return Text('Dept ${value.toInt() + 1}');
                },
              ),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                interval: 1,
                getTitlesWidget: (value, meta) {
                  return Text(value.toString());
                },
              ),
            ),
          ),
          gridData: FlGridData(show: false),
          borderData: FlBorderData(show: false),
          barTouchData: BarTouchData(
            enabled: true,
            touchTooltipData: BarTouchTooltipData(
              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                return BarTooltipItem(
                  'Score: ${rod.toY.toStringAsFixed(1)}',
                  const TextStyle(color: Colors.white),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class PerformanceData {
  final String department;
  final double score;
  final int employeeCount;

  PerformanceData({
    required this.department,
    required this.score,
    required this.employeeCount,
  });
}
