import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:hr360/services/auth_service.dart';
import 'package:hr360/services/reports_service.dart';
import 'package:hr360/models/analytics.dart';
import 'package:hr360/models/user.dart';
import 'package:hr360/theme.dart';
import 'package:fl_chart/fl_chart.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  final ReportsService _reportsService = ReportsService();
  AnalyticsData? _analyticsData;
  bool _isLoading = true;
  UserRole _userRole = UserRole.employee;
  String _selectedDateRange = 'This Month';
  String _selectedDepartment = 'All';
  String _selectedLocation = 'All';

  final List<String> _dateRanges = ['Today', 'This Week', 'This Month', 'This Quarter', 'This Year', 'Custom'];
  final List<String> _departments = ['All', 'IT', 'HR', 'Finance', 'Marketing', 'Operations'];
  final List<String> _locations = ['All', 'New York', 'London', 'Mumbai', 'Singapore'];

  @override
  void initState() {
    super.initState();
    _loadUserRole();
    _loadAnalyticsData();
  }

  Future<void> _loadUserRole() async {
    final authService = Provider.of<AuthService>(context, listen: false);
    final user = authService.currentUser;
    if (user != null) {
      setState(() {
        _userRole = user.role;
      });
    }
  }

  Future<void> _loadAnalyticsData() async {
    setState(() => _isLoading = true);
    try {
      final authService = Provider.of<AuthService>(context, listen: false);
      final user = authService.currentUser;
      final orgId = user?.organizationId ?? '';
      
      final data = await _reportsService.getAnalyticsData(orgId);
      setState(() {
        _analyticsData = data;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load analytics: $e')),
        );
      }
    }
  }

  void _exportToCSV() {
    if (_analyticsData == null) return;

    final csvData = _generateCSV();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Export CSV'),
        content: SingleChildScrollView(
          child: SelectableText(csvData),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  String _generateCSV() {
    final buffer = StringBuffer();
    buffer.writeln('KPI Summary');
    buffer.writeln('Title,Value,Trend');
    for (final kpi in _analyticsData!.kpis) {
      buffer.writeln('${kpi.title},${kpi.value},${kpi.trend ?? ''}');
    }
    buffer.writeln('');
    buffer.writeln('Charts Data');
    for (final entry in _analyticsData!.charts.entries) {
      buffer.writeln(entry.key);
      buffer.writeln('Label,Value');
      for (final data in entry.value) {
        buffer.writeln('${data.label},${data.value}');
      }
      buffer.writeln('');
    }
    return buffer.toString();
  }

  Widget _buildHeader() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 600;
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Filters & Controls',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              isWide
                  ? Row(
                      children: [
                        Expanded(child: _buildDropdown('Date Range', _selectedDateRange, _dateRanges, (value) => setState(() => _selectedDateRange = value!))),
                        const SizedBox(width: 16),
                        Expanded(child: _buildDropdown('Department', _selectedDepartment, _departments, (value) => setState(() => _selectedDepartment = value!))),
                        const SizedBox(width: 16),
                        Expanded(child: _buildDropdown('Location', _selectedLocation, _locations, (value) => setState(() => _selectedLocation = value!))),
                      ],
                    )
                  : Column(
                      children: [
                        _buildDropdown('Date Range', _selectedDateRange, _dateRanges, (value) => setState(() => _selectedDateRange = value!)),
                        const SizedBox(height: 12),
                        _buildDropdown('Department', _selectedDepartment, _departments, (value) => setState(() => _selectedDepartment = value!)),
                        const SizedBox(height: 12),
                        _buildDropdown('Location', _selectedLocation, _locations, (value) => setState(() => _selectedLocation = value!)),
                      ],
                    ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDropdown(String label, String value, List<String> items, ValueChanged<String?> onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelMedium),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            border: Border.all(color: Theme.of(context).colorScheme.outline),
            borderRadius: BorderRadius.circular(8),
          ),
          child: DropdownButton<String>(
            value: value,
            isExpanded: true,
            underline: const SizedBox(),
            items: items.map((item) => DropdownMenuItem(value: item, child: Text(item))).toList(),
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }

  Widget _buildKPISummary() {
    if (_analyticsData == null) return const SizedBox();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'KPI Summary',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            final crossAxisCount = constraints.maxWidth > 1200 ? 6 : constraints.maxWidth > 800 ? 4 : constraints.maxWidth > 600 ? 3 : 2;
            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: crossAxisCount,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                childAspectRatio: 1.2,
              ),
              itemCount: _analyticsData!.kpis.length,
              itemBuilder: (context, index) {
                final kpi = _analyticsData!.kpis[index];
                return _buildKPICard(kpi);
              },
            );
          },
        ),
      ],
    );
  }

  Widget _buildKPICard(KPI kpi) {
    final color = _getColorFromString(kpi.color);
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [color.withValues(alpha: 0.1), color.withValues(alpha: 0.05)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(_getIconFromString(kpi.icon), color: color, size: 32),
            const SizedBox(height: 8),
            Text(
              kpi.value,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              kpi.title,
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            if (kpi.trend != null) ...[
              const SizedBox(height: 4),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    kpi.trend!.startsWith('+') ? Icons.trending_up : Icons.trending_down,
                    color: kpi.trend!.startsWith('+') ? Colors.green : Colors.red,
                    size: 16,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    kpi.trend!,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: kpi.trend!.startsWith('+') ? Colors.green : Colors.red,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Color _getColorFromString(String color) {
    switch (color) {
      case 'blue':
        return Theme.of(context).colorScheme.primary;
      case 'green':
        return Theme.of(context).colorScheme.tertiary;
      case 'orange':
        return LightModeColors.lightWarning;
      case 'red':
        return Theme.of(context).colorScheme.error;
      default:
        return Theme.of(context).colorScheme.secondary;
    }
  }

  IconData _getIconFromString(String icon) {
    switch (icon) {
      case 'people':
        return Icons.people;
      case 'person_add':
        return Icons.person_add;
      case 'trending_down':
        return Icons.trending_down;
      case 'calendar_today':
        return Icons.calendar_today;
      case 'attach_money':
        return Icons.attach_money;
      default:
        return Icons.analytics;
    }
  }

  Widget _buildAnalyticsSections() {
    if (_analyticsData == null) return const SizedBox();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Temporarily show all sections until RolePermissions is properly imported
        _buildEmployeeAnalytics(),
        _buildAttendanceReports(),
        _buildPayrollCompensation(),
        _buildPerformanceProductivity(),
        _buildRecruitmentTraining(),
      ],
    );
  }

  Widget _buildEmployeeAnalytics() {
    return _buildSection(
      'Employee Analytics',
      [
        _buildChartCard('Department Distribution', _buildPieChart(_analyticsData!.charts['department_distribution'] ?? [])),
        _buildChartCard('Gender Distribution', _buildPieChart(_analyticsData!.charts['gender_distribution'] ?? [])),
        _buildChartCard('Designation Distribution', _buildBarChart(_analyticsData!.charts['designation_distribution'] ?? [])),
      ],
    );
  }

  Widget _buildAttendanceReports() {
    return _buildSection(
      'Attendance & Leave Reports',
      [
        _buildChartCard('Monthly Attendance Trends', _buildLineChart(_analyticsData!.charts['attendance_trends'] ?? [])),
        _buildChartCard('Leave Usage by Type', _buildStackedBarChart(_analyticsData!.charts['leave_usage'] ?? [])),
      ],
    );
  }

  Widget _buildPayrollCompensation() {
    return _buildSection(
      'Payroll & Compensation',
      [
        _buildKPICard(_analyticsData!.kpis.firstWhere((kpi) => kpi.title == 'Total Payroll Cost')),
        _buildChartCard('Department-wise Salary Distribution', _buildBarChart(_analyticsData!.charts['salary_distribution'] ?? [])),
      ],
    );
  }

  Widget _buildPerformanceProductivity() {
    return _buildSection(
      'Performance & Productivity',
      [
        _buildChartCard('Performance Rating Distribution', _buildBarChart(_analyticsData!.charts['performance_ratings'] ?? [])),
        _buildDataTable('Top Performers', _analyticsData!.tables['top_performers'] ?? []),
      ],
    );
  }

  Widget _buildRecruitmentTraining() {
    return _buildSection(
      'Recruitment & Training',
      [
        _buildKPICard(_analyticsData!.kpis.firstWhere((kpi) => kpi.title == 'Open Positions')),
        _buildChartCard('Time-to-Hire Trend', _buildLineChart(_analyticsData!.charts['time_to_hire'] ?? [])),
      ],
    );
  }

  Widget _buildSection(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 32),
        Text(
          title,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        ...children,
      ],
    );
  }

  Widget _buildChartCard(String title, Widget chart) {
    return Card(
      elevation: 4,
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(height: 200, child: chart),
          ],
        ),
      ),
    );
  }

  Widget _buildPieChart(List<ChartData> data) {
    return PieChart(
      PieChartData(
        sections: data.map((item) {
          final color = _getColorFromString(item.color ?? 'blue');
          return PieChartSectionData(
            value: item.value,
            title: '${item.label}\n${item.value.toInt()}',
            color: color,
            radius: 60,
            titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildBarChart(List<ChartData> data) {
    return BarChart(
      BarChartData(
        barGroups: data.asMap().entries.map((entry) {
          final index = entry.key;
          final item = entry.value;
          return BarChartGroupData(
            x: index,
            barRods: [
              BarChartRodData(
                toY: item.value,
                color: Theme.of(context).colorScheme.primary,
                width: 16,
              ),
            ],
          );
        }).toList(),
        titlesData: FlTitlesData(
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                final index = value.toInt();
                if (index >= 0 && index < data.length) {
                  return Text(data[index].label, style: const TextStyle(fontSize: 10));
                }
                return const Text('');
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(showTitles: true),
          ),
        ),
      ),
    );
  }

  Widget _buildLineChart(List<ChartData> data) {
    return LineChart(
      LineChartData(
        lineBarsData: [
          LineChartBarData(
            spots: data.asMap().entries.map((entry) {
              return FlSpot(entry.key.toDouble(), entry.value.value);
            }).toList(),
            isCurved: true,
            color: Theme.of(context).colorScheme.primary,
            barWidth: 3,
            belowBarData: BarAreaData(show: false),
          ),
        ],
        titlesData: FlTitlesData(
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                final index = value.toInt();
                if (index >= 0 && index < data.length) {
                  return Text(data[index].label, style: const TextStyle(fontSize: 10));
                }
                return const Text('');
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(showTitles: true),
          ),
        ),
      ),
    );
  }

  Widget _buildStackedBarChart(List<ChartData> data) {
    // Simplified stacked bar chart
    return _buildBarChart(data);
  }

  Widget _buildDataTable(String title, List<Map<String, dynamic>> data) {
    if (data.isEmpty) return const SizedBox();
    return Card(
      elevation: 4,
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columns: data.first.keys.map((key) => DataColumn(label: Text(key))).toList(),
                rows: data.map((row) {
                  return DataRow(
                    cells: row.values.map((value) => DataCell(Text(value.toString()))).toList(),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (_analyticsData == null) {
      return const Scaffold(
        body: Center(child: Text('No data available.')),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('HR Reports & Analytics'),
        actions: [
          IconButton(
            icon: const Icon(Icons.file_download),
            onPressed: _exportToCSV,
            tooltip: 'Export to CSV',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadAnalyticsData,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 24),
              _buildKPISummary(),
              const SizedBox(height: 32),
              _buildAnalyticsSections(),
            ],
          ),
        ),
      ),
    );
  }
}
