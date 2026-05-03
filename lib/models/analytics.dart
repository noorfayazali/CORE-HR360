import 'package:json_annotation/json_annotation.dart';
import 'package:hr360/models/user.dart';

part 'analytics.g.dart';

@JsonSerializable()
class KPI {
  final String title;
  final String value;
  final String? trend;
  final String icon;
  final String color;

  KPI({
    required this.title,
    required this.value,
    this.trend,
    required this.icon,
    required this.color,
  });

  factory KPI.fromJson(Map<String, dynamic> json) => _$KPIFromJson(json);
  Map<String, dynamic> toJson() => _$KPIToJson(this);
}

@JsonSerializable()
class ChartData {
  final String label;
  final double value;
  final String? color;

  ChartData({
    required this.label,
    required this.value,
    this.color,
  });

  factory ChartData.fromJson(Map<String, dynamic> json) => _$ChartDataFromJson(json);
  Map<String, dynamic> toJson() => _$ChartDataToJson(this);
}

@JsonSerializable()
class Activity {
  final String id;
  final String description;
  final DateTime timestamp;

  Activity({
    required this.id,
    required this.description,
    required this.timestamp,
  });

  factory Activity.fromJson(Map<String, dynamic> json) => _$ActivityFromJson(json);
  Map<String, dynamic> toJson() => _$ActivityToJson(this);
}

@JsonSerializable()
class ChartDataPoint {
  final String label;
  final double value;

  ChartDataPoint(this.label, this.value);

  factory ChartDataPoint.fromJson(Map<String, dynamic> json) => _$ChartDataPointFromJson(json);
  Map<String, dynamic> toJson() => _$ChartDataPointToJson(this);
}

@JsonSerializable()
class AnalyticsData {
  final List<KPI> kpis;
  final Map<String, List<ChartData>> charts;
  final Map<String, List<Map<String, dynamic>>> tables;
  final int totalEmployees;
  final int activeProjects;
  final List<Activity> recentActivities;
  final List<ChartDataPoint> chartData;

  AnalyticsData({
    required this.kpis,
    required this.charts,
    required this.tables,
    required this.totalEmployees,
    required this.activeProjects,
    required this.recentActivities,
    required this.chartData,
  });

  factory AnalyticsData.fromJson(Map<String, dynamic> json) => _$AnalyticsDataFromJson(json);
  Map<String, dynamic> toJson() => _$AnalyticsDataToJson(this);
}



class RolePermissions {
  static const Map<UserRole, List<String>> permissions = {
    UserRole.admin: ['all'],
    UserRole.hr: ['kpis', 'employee_analytics', 'attendance_reports', 'payroll_compensation', 'performance_productivity', 'recruitment_training'],
    UserRole.manager: ['kpis', 'employee_analytics', 'attendance_reports', 'performance_productivity'],
    UserRole.employee: ['kpis', 'personal_performance'],
  };

  static bool hasPermission(UserRole role, String section) {
    return (permissions[role]?.contains(section) ?? false) || (permissions[role]?.contains('all') ?? false);
  }
}
