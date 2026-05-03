
import 'package:flutter/material.dart';
import 'package:hr360/services/system_health_service.dart';
import 'package:hr360/theme/app_colors.dart';

class SystemHealthDashboard extends StatefulWidget {
  const SystemHealthDashboard({super.key});

  @override
  State<SystemHealthDashboard> createState() => _SystemHealthDashboardState();
}

class _SystemHealthDashboardState extends State<SystemHealthDashboard> {
  final SystemHealthService _service = SystemHealthService();
  Map<String, dynamic> _healthData = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadHealth();
  }

  Future<void> _loadHealth() async {
    final data = await _service.getSystemHealth();
    if (mounted) {
      setState(() {
        _healthData = data;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('System Health Monitor'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              setState(() => _isLoading = true);
              _loadHealth();
            },
          )
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildStatusHeader(),
                  const SizedBox(height: 20),
                  const Text('Component Status', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  if (_healthData['checks'] != null) ...[
                    _buildCheckCard('Database', _healthData['checks']['database']),
                    _buildCheckCard('Backups', _healthData['checks']['backup']),
                    _buildCheckCard('Disk', _healthData['checks']['disk']),
                  ]
                ],
              ),
            ),
    );
  }

  Widget _buildStatusHeader() {
    final status = _healthData['status'] ?? 'Unknown';
    Color color = Colors.grey;
    if (status == 'Healthy') color = Colors.green;
    if (status == 'Warning') color = Colors.orange;
    if (status == 'Degraded' || status == 'Critical') color = Colors.red;

    final scoreStr = _healthData['score'] != null ? ' - Score: ${_healthData['score']}' : '';
    
    return Card(
      color: color.withValues(alpha: 0.1),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Row(
          children: [
            Icon(
              status == 'Healthy' ? Icons.check_circle : Icons.warning,
              color: color,
              size: 40,
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('System Status', style: TextStyle(fontSize: 14)),
                  Text(
                    '${status.toUpperCase()}$scoreStr',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: color),
                  ),
                  Text('Last Updated: ${_healthData['timestamp'] ?? ''}'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCheckCard(String title, Map<String, dynamic>? data) {
    if (data == null) return const SizedBox.shrink();
    
    final status = data['status'] ?? 'Unknown';
    final color = status == 'OK' ? Colors.green : (status == 'Warning' ? Colors.orange : Colors.red);

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: Icon(Icons.dns, color: color), // Generic icon
        title: Text(title),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: color),
          ),
          child: Text(status, style: TextStyle(color: color, fontWeight: FontWeight.bold)),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: data.entries
              .where((e) => e.key != 'status')
              .map((e) => Text('${e.key}: ${e.value}'))
              .toList(),
        ),
      ),
    );
  }
}
