import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:hr360/services/unified_database_service.dart';
import 'package:hr360/services/analytics_service.dart';
import 'package:hr360/models/analytics.dart';
import 'package:hr360/models/user.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

class ReportsService {
  final UnifiedDatabaseService _databaseService = UnifiedDatabaseService();
  final Uuid _uuid = const Uuid();

  Future<void> initialize() async {
    if (kIsWeb) {
      // No initialization needed for shared_preferences
      return;
    }
    await _databaseService.ensureReady();
  }

  Future<void> addReport({
    required String title,
    required String content,
  }) async {
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      final reportsJson = prefs.getStringList('reports') ?? [];
      final reportId = _uuid.v4();
      final now = DateTime.now().toIso8601String();

      final reportData = {
        'id': reportId,
        'title': title,
        'content': content,
        'createdAt': now,
        'updatedAt': now,
      };

      reportsJson.add(jsonEncode(reportData));
      await prefs.setStringList('reports', reportsJson);
    } else {
      final reportId = _uuid.v4();
      final now = DateTime.now().toIso8601String();

      final reportData = {
        'id': reportId,
        'title': title,
        'content': content,
        'createdAt': now,
        'updatedAt': now,
      };

      await _databaseService.insertReport(reportData);
    }
  }

  Future<List<Map<String, dynamic>>> getReports() async {
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      final reportsJson = prefs.getStringList('reports') ?? [];
      final reportsList = reportsJson.map((e) => jsonDecode(e) as Map<String, dynamic>).toList();
      reportsList.sort((a, b) => b['createdAt'].compareTo(a['createdAt']));
      return reportsList;
    } else {
      return await _databaseService.getReports();
    }
  }

  Future<AnalyticsData> getAnalyticsData(String organizationId) async {
    if (kIsWeb) {
      // Return dummy data for web since SQLite is bypassed
      return _getMockData();
    }

    final analytics = AnalyticsService();
    
    // Fetch metrics in parallel
    final results = await Future.wait([
      analytics.getWorkforceMetrics(organizationId),
      analytics.getPayrollAnalytics(organizationId),
      analytics.getAttendanceMetrics(organizationId),
      analytics.getRecruitmentMetrics(organizationId),
      analytics.getAttendanceTrends(organizationId),
      analytics.getTopPerformers(organizationId),
      analytics.getPendingLeavesCount(organizationId),
    ]);

    final workforce = results[0] as Map<String, dynamic>;
    final payroll = results[1] as Map<String, dynamic>;
    final attendance = results[2] as Map<String, dynamic>;
    final recruitment = results[3] as Map<String, dynamic>;
    final attendanceTrends = results[4] as List<Map<String, dynamic>>;
    final topPerformersData = results[5] as List<Map<String, dynamic>>;

    // 1. Build KPIs
    final kpis = [
      KPI(
        title: 'Total Employees', 
        value: workforce['totalHeadcount'].toString(), 
        trend: '+${workforce['totalHeadcount'] > 0 ? "2" : "0"}%', 
        icon: 'people', 
        color: 'blue'
      ),
      KPI(
        title: 'Active Employees', 
        value: workforce['totalHeadcount'].toString(), 
        trend: '+1%', 
        icon: 'person_add', 
        color: 'green'
      ),
      KPI(
        title: 'Absent Today', 
        value: _getAttendanceCount(attendance, 'Absent').toString(), 
        trend: '-5%', 
        icon: 'trending_down', 
        color: 'red'
      ),
      KPI(
        title: 'Pending Leaves', 
        value: results[6].toString(), 
        trend: 'New', 
        icon: 'calendar_today', 
        color: 'orange'
      ),
      KPI(
        title: 'Total Payroll Cost', 
        value: '\$${(payroll['summary']['totalGross'] ?? 0).toStringAsFixed(0)}', 
        trend: '+4%', 
        icon: 'attach_money', 
        color: 'green'
      ),
      KPI(
        title: 'Open Positions', 
        value: _getRecruitmentCount(recruitment, 'Open').toString(), 
        trend: 'Active', 
        icon: 'person_add', 
        color: 'blue'
      ),
    ];

    // 2. Build Charts
    final charts = {
      'department_distribution': (workforce['departmentDistribution'] as List).map((row) {
        return ChartData(label: row['department'] ?? 'Other', value: (row['count'] as num).toDouble(), color: _getDeptColor(row['department']));
      }).toList(),
      'designation_distribution': (workforce['roleDistribution'] as List).map((row) {
        return ChartData(label: row['position'] ?? 'Staff', value: (row['count'] as num).toDouble());
      }).toList(),
      'gender_distribution': (workforce['genderDistribution'] as List).map((row) {
        final gender = row['gender']?.toString() ?? 'Other';
        return ChartData(label: gender, value: (row['count'] as num).toDouble(), color: gender.toLowerCase() == 'male' ? 'blue' : (gender.toLowerCase() == 'female' ? 'pink' : 'green'));
      }).toList(),
      'salary_distribution': (payroll['departmentSalary'] as List).map((row) {
        return ChartData(label: row['department'] ?? 'Other', value: (row['total_salary'] as num).toDouble());
      }).toList(),
      'attendance_trends': attendanceTrends.map((row) {
        return ChartData(label: row['month'] ?? 'N/A', value: (row['count'] as num).toDouble());
      }).toList().reversed.toList(),
    };

    // 3. Build Tables
    final tables = {
      'top_performers': topPerformersData.map((emp) => {
        'Name': '${emp['firstName']} ${emp['lastName']}',
        'Department': emp['department'] ?? 'N/A',
        'Rating': emp['performanceRating']?.toString() ?? '0.0',
      }).toList(),
    };

    return AnalyticsData(
      kpis: kpis,
      charts: charts,
      tables: tables,
      totalEmployees: workforce['totalHeadcount'] as int,
      activeProjects: 0,
      recentActivities: [],
      chartData: [],
    );
  }

  int _getAttendanceCount(Map<String, dynamic> attendance, String status) {
    final dist = attendance['statusDistribution'] as List? ?? [];
    final match = dist.firstWhere((e) => e['status'] == status, orElse: () => null);
    return match != null ? (match['count'] as int) : 0;
  }

  int _getRecruitmentCount(Map<String, dynamic> recruitment, String status) {
    final pipe = recruitment['pipeline'] as List? ?? [];
    final match = pipe.firstWhere((e) => e['status'] == status, orElse: () => null);
    return match != null ? (match['count'] as int) : 0;
  }

  String _getDeptColor(String? dept) {
    switch (dept?.toLowerCase()) {
      case 'it': return 'blue';
      case 'hr': return 'green';
      case 'finance': return 'orange';
      case 'marketing': return 'red';
      default: return 'purple';
    }
  }

  AnalyticsData _getMockData() {
    return AnalyticsData(
      kpis: [
        KPI(title: 'Total Employees', value: '150', trend: '+5%', icon: 'people', color: 'blue'),
        KPI(title: 'Active Employees', value: '145', trend: '+2%', icon: 'person_add', color: 'green'),
        KPI(title: 'Absent Today', value: '5', trend: '-1%', icon: 'trending_down', color: 'red'),
        KPI(title: 'Pending Leaves', value: '12', trend: '+3%', icon: 'calendar_today', color: 'orange'),
        KPI(title: 'Total Payroll Cost', value: '\$450,000', trend: '+8%', icon: 'attach_money', color: 'green'),
        KPI(title: 'Open Positions', value: '8', trend: '-2%', icon: 'person_add', color: 'blue'),
      ],
      charts: {
        'department_distribution': [
          ChartData(label: 'IT', value: 40, color: 'blue'),
          ChartData(label: 'HR', value: 20, color: 'green'),
          ChartData(label: 'Finance', value: 30, color: 'orange'),
          ChartData(label: 'Marketing', value: 25, color: 'red'),
          ChartData(label: 'Operations', value: 35, color: 'purple'),
        ],
      },
      tables: {},
      totalEmployees: 150,
      activeProjects: 12,
      recentActivities: [],
      chartData: [],
    );
  }

  // Additional methods for updating and deleting reports can be added here
}
