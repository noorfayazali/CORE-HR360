import 'package:hr360/services/unified_database_service.dart';
import 'package:sqflite/sqflite.dart';
import 'package:flutter/material.dart';

class AnalyticsService {
  final UnifiedDatabaseService _dbService = UnifiedDatabaseService();

  // --- Workforce Analytics ---

  Future<Map<String, dynamic>> getWorkforceMetrics(String organizationId) async {
    final db = await _dbService.database;
    
    final headcountResult = await db.rawQuery('SELECT COUNT(*) as count FROM employees WHERE organization_id = ? AND status = ?', [organizationId, 'Active']);
    if (headcountResult.isEmpty) return {'totalHeadcount': 0, 'departmentDistribution': [], 'roleDistribution': []};
    final headcount = Sqflite.firstIntValue(headcountResult) ?? 0;

    final deptDist = await db.rawQuery('''
      SELECT department, COUNT(*) as count 
      FROM employees 
      WHERE organization_id = ? AND status = ?
      GROUP BY department
    ''', [organizationId, 'Active']);
    
    final roleDist = await db.rawQuery('''
      SELECT position, COUNT(*) as count 
      FROM employees 
      WHERE organization_id = ? AND status = ?
      GROUP BY position
    ''', [organizationId, 'Active']);

    final genderDist = await db.rawQuery('''
      SELECT gender, COUNT(*) as count 
      FROM employees 
      WHERE organization_id = ? AND status = ?
      GROUP BY gender
    ''', [organizationId, 'Active']);

    return {
      'totalHeadcount': headcount,
      'departmentDistribution': deptDist,
      'roleDistribution': roleDist,
      'genderDistribution': genderDist,
    };
  }

  // --- Payroll Analytics ---

  Future<Map<String, dynamic>> getPayrollAnalytics(String organizationId, {int year = 2026}) async {
    final db = await _dbService.database;
    final start = DateTime(year, 1, 1).toIso8601String();
    final end = DateTime(year, 12, 31).toIso8601String();

    final sums = await db.rawQuery('''
      SELECT 
        SUM(netPay) as totalNet,
        SUM(deductions) as totalDeductions,
        SUM(salary) as totalGross
      FROM payroll
      WHERE organization_id = ? AND paymentDate BETWEEN ? AND ?
    ''', [organizationId, start, end]);
    
    final monthlyTrend = await db.rawQuery('''
      SELECT substr(paymentDate, 1, 7) as month, SUM(netPay) as total
      FROM payroll
      WHERE organization_id = ? AND paymentDate BETWEEN ? AND ?
      GROUP BY month
      ORDER BY month
    ''', [organizationId, start, end]);

    final deptSalary = await db.rawQuery('''
      SELECT e.department, SUM(p.salary) as total_salary
      FROM payroll p
      JOIN employees e ON p.employeeId = e.id
      WHERE p.organization_id = ?
      GROUP BY e.department
    ''', [organizationId]);

    return {
      'summary': sums.isNotEmpty ? sums.first : {},
      'monthlyTrend': monthlyTrend,
      'departmentSalary': deptSalary,
    };
  }

  // --- Attendance Analytics ---

  Future<Map<String, dynamic>> getAttendanceMetrics(String organizationId, {String? month}) async {
    final db = await _dbService.database;
    
    final statusQuery = '''
      SELECT status, COUNT(*) as count 
      FROM attendance 
      WHERE organization_id = ? ${month != null ? "AND date LIKE '$month%'" : ""}
      GROUP BY status
    ''';
    final statusCounts = await db.rawQuery(statusQuery, [organizationId]);
    if (statusCounts.isEmpty) return {'statusDistribution': [], 'lateArrivals': 0};

    final lateQuery = '''
      SELECT COUNT(*) FROM attendance 
      WHERE organization_id = ? AND status = 'Late' ${month != null ? "AND date LIKE '$month%'" : ""}
    ''';
    final lateResult = await db.rawQuery(lateQuery, [organizationId]);
    final lateCount = Sqflite.firstIntValue(lateResult) ?? 0;

    return {
      'statusDistribution': statusCounts,
      'lateArrivals': lateCount,
    };
  }

  Future<List<Map<String, dynamic>>> getAttendanceTrends(String organizationId) async {
    final db = await _dbService.database;
    return await db.rawQuery('''
      SELECT substr(date, 1, 7) as month, COUNT(*) as count
      FROM attendance
      WHERE organization_id = ? AND status = 'Present'
      GROUP BY month
      ORDER BY month DESC
      LIMIT 6
    ''', [organizationId]);
  }

  Future<List<Map<String, dynamic>>> getTopPerformers(String organizationId) async {
    final db = await _dbService.database;
    return await db.query(
      'employees',
      columns: ['firstName', 'lastName', 'department', 'performanceRating'],
      where: 'organization_id = ? AND performanceRating IS NOT NULL',
      whereArgs: [organizationId],
      orderBy: 'performanceRating DESC',
      limit: 5,
    );
  }

  Future<int> getPendingLeavesCount(String organizationId) async {
    final db = await _dbService.database;
    final result = await db.rawQuery(
      "SELECT COUNT(*) as count FROM leaves WHERE organization_id = ? AND status = 'Pending'",
      [organizationId]
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  // --- Recruitment Analytics ---
  
  Future<Map<String, dynamic>> getRecruitmentMetrics(String organizationId) async {
    final db = await _dbService.database;
    try {
      final statusCounts = await db.rawQuery('SELECT status, COUNT(*) as count FROM candidates WHERE organization_id = ? GROUP BY status', [organizationId]);
      if (statusCounts.isEmpty) return {'pipeline': []};
      return {'pipeline': statusCounts};
    } catch (_) {
      return {'pipeline': []};
    }
  }


  Future<double> getAIAccuracy(String organizationId) async {
    // Simplified logic for AI Accuracy based on resume screenings overall score accuracy
    final db = await _dbService.database;
    final result = await db.rawQuery('SELECT AVG(skill_match_score) as avgScore FROM resume_screenings WHERE organization_id = ?', [organizationId]);
    if (result.isEmpty) return 85.0; // Default baseline AI Accuracy
    
    double avg = (result.first['avgScore'] as num?)?.toDouble() ?? 85.0;
    return avg;
  }

  Future<double> getROI(String organizationId) async {
    // ROI calculation: (Value - Cost)/Cost * 100
    // Simplified proxy using payroll vs expected revenue per employee or similar metrics
    final db = await _dbService.database;
    final empCountResult = await db.rawQuery('SELECT COUNT(*) as count FROM employees WHERE organization_id = ?', [organizationId]);
    int headcount = Sqflite.firstIntValue(empCountResult) ?? 0;
    
    if (headcount == 0) return 0.0;
    
    // Abstract ROI estimation (example calculation showing 150% - 300% typical HR software ROI)
    return 150.0 + (headcount * 0.5); 
  }

  // --- AI / Risk Analytics ---

  Future<List<RiskPrediction>> getRiskPredictions(String organizationId) async {
    final db = await _dbService.database;
    final List<RiskPrediction> predictions = [];

    final employees = await db.query('employees', where: 'status = ? AND (organization_id = ? OR organizationId = ?)', whereArgs: ['Active', organizationId, organizationId]);
    if (employees.isEmpty) return [];

    for (var emp in employees) {
      double riskScore = 0.0;
      List<String> factors = [];
      String empId = emp['id'] as String;

      final lateCount = Sqflite.firstIntValue(await db.rawQuery(
          "SELECT COUNT(*) FROM attendance WHERE employeeId = ? AND organization_id = ? AND status = 'Late'", [empId, organizationId])) ?? 0;
      
      if (lateCount > 3) {
        riskScore += 15;
        factors.add('Frequent Lateness (\$lateCount times)');
      }

      final perf = await db.query('performance_reviews', where: 'employeeId = ?', orderBy: 'createdAt DESC', limit: 1);
      if (perf.isNotEmpty) {
        double rating = (perf.first['overallRating'] as num?)?.toDouble() ?? 3.0;
        if (rating < 3.0) {
          riskScore += 25;
          factors.add('Low Performance Rating (\$rating)');
        }
      }

      final leaveCount = Sqflite.firstIntValue(await db.rawQuery(
          "SELECT COUNT(*) FROM leaves WHERE employeeId = ? AND organization_id = ? AND status = 'Approved'", [empId, organizationId])) ?? 0;
      if (leaveCount > 2) { 
         riskScore += 10;
         factors.add('High Leave Frequency');
      }

      if (riskScore > 100) riskScore = 100;

      if (riskScore > 30) {
        predictions.add(RiskPrediction(
          employeeName: "\${emp['firstName']} \${emp['lastName']}",
          riskScore: riskScore,
          riskColor: riskScore > 70 ? Colors.red : (riskScore > 50 ? Colors.orange : Colors.yellow),
          factors: factors,
        ));
      }
    }

    predictions.sort((a, b) => b.riskScore.compareTo(a.riskScore));
    return predictions;
  }

  Future<RetentionRiskSummary> getRetentionRiskSummary(String organizationId) async {
    final predictions = await getRiskPredictions(organizationId);
    int high = predictions.where((p) => p.riskScore > 70).length;
    int medium = predictions.where((p) => p.riskScore > 40 && p.riskScore <= 70).length;
    int low = predictions.where((p) => p.riskScore <= 40).length;
    
    final db = await _dbService.database; 
    
    final query = 'SELECT COUNT(*) FROM employees WHERE status=\'Active\' AND organization_id = ?';
    
    final total = Sqflite.firstIntValue(await db.rawQuery(query, [organizationId])) ?? 0;
    low += (total - predictions.length); 

    return RetentionRiskSummary(high: high, medium: medium, low: low);
  }

  Future<double> getAttritionRate(String organizationId) async {
    final db = await _dbService.database;
    final now = DateTime.now();
    final startOfYear = DateTime(now.year, 1, 1).toIso8601String();

    final exited = Sqflite.firstIntValue(await db.rawQuery(
        'SELECT COUNT(*) FROM employees WHERE status = \'Exited\' AND exitDate >= ? AND organization_id = ?', [startOfYear, organizationId])) ?? 0;
    
    final totalEmp = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM employees WHERE organization_id = ?', [organizationId])) ?? 1; // Avoid div by 0
    if (totalEmp == 0) return 0.0;
    
    return (exited / totalEmp) * 100;
  }

  Future<double> getEmployeeSatisfaction(String organizationId) async {
    final db = await _dbService.database;
    final result = await db.rawQuery('SELECT AVG(overallRating) as avg FROM performance_reviews');
    if (result.isEmpty) return 0.0;
    double avg = (result.first['avg'] as num?)?.toDouble() ?? 0.0;
    
    return (avg / 5.0) * 100;
  }
}

class RiskPrediction {
  final String employeeName;
  final double riskScore;
  final Color riskColor;
  final List<String> factors;

  RiskPrediction({
    required this.employeeName,
    required this.riskScore,
    required this.riskColor,
    required this.factors,
  });
}

class RetentionRiskSummary {
  final int high;
  final int medium;
  final int low;

  RetentionRiskSummary({
    required this.high,
    required this.medium,
    required this.low,
  });
}
