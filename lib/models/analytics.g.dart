// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'analytics.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

KPI _$KPIFromJson(Map<String, dynamic> json) => KPI(
      title: json['title'] as String,
      value: json['value'] as String,
      trend: json['trend'] as String?,
      icon: json['icon'] as String,
      color: json['color'] as String,
    );

Map<String, dynamic> _$KPIToJson(KPI instance) => <String, dynamic>{
      'title': instance.title,
      'value': instance.value,
      'trend': instance.trend,
      'icon': instance.icon,
      'color': instance.color,
    };

ChartData _$ChartDataFromJson(Map<String, dynamic> json) => ChartData(
      label: json['label'] as String,
      value: (json['value'] as num).toDouble(),
      color: json['color'] as String?,
    );

Map<String, dynamic> _$ChartDataToJson(ChartData instance) => <String, dynamic>{
      'label': instance.label,
      'value': instance.value,
      'color': instance.color,
    };

Activity _$ActivityFromJson(Map<String, dynamic> json) => Activity(
      id: json['id'] as String,
      description: json['description'] as String,
      timestamp: DateTime.parse(json['timestamp'] as String),
    );

Map<String, dynamic> _$ActivityToJson(Activity instance) => <String, dynamic>{
      'id': instance.id,
      'description': instance.description,
      'timestamp': instance.timestamp.toIso8601String(),
    };

ChartDataPoint _$ChartDataPointFromJson(Map<String, dynamic> json) =>
    ChartDataPoint(
      json['label'] as String,
      (json['value'] as num).toDouble(),
    );

Map<String, dynamic> _$ChartDataPointToJson(ChartDataPoint instance) =>
    <String, dynamic>{
      'label': instance.label,
      'value': instance.value,
    };

AnalyticsData _$AnalyticsDataFromJson(Map<String, dynamic> json) =>
    AnalyticsData(
      kpis: (json['kpis'] as List<dynamic>)
          .map((e) => KPI.fromJson(e as Map<String, dynamic>))
          .toList(),
      charts: (json['charts'] as Map<String, dynamic>).map(
        (k, e) => MapEntry(
            k,
            (e as List<dynamic>)
                .map((e) => ChartData.fromJson(e as Map<String, dynamic>))
                .toList()),
      ),
      tables: (json['tables'] as Map<String, dynamic>).map(
        (k, e) => MapEntry(
            k,
            (e as List<dynamic>)
                .map((e) => e as Map<String, dynamic>)
                .toList()),
      ),
      totalEmployees: (json['totalEmployees'] as num).toInt(),
      activeProjects: (json['activeProjects'] as num).toInt(),
      recentActivities: (json['recentActivities'] as List<dynamic>)
          .map((e) => Activity.fromJson(e as Map<String, dynamic>))
          .toList(),
      chartData: (json['chartData'] as List<dynamic>)
          .map((e) => ChartDataPoint.fromJson(e as Map<String, dynamic>))
          .toList(),
    );

Map<String, dynamic> _$AnalyticsDataToJson(AnalyticsData instance) =>
    <String, dynamic>{
      'kpis': instance.kpis,
      'charts': instance.charts,
      'tables': instance.tables,
      'totalEmployees': instance.totalEmployees,
      'activeProjects': instance.activeProjects,
      'recentActivities': instance.recentActivities,
      'chartData': instance.chartData,
    };
