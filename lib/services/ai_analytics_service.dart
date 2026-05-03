import 'dart:async';
import 'package:hr360/services/unified_database_service.dart';

class AIAnalyticsService {
  final UnifiedDatabaseService _database = UnifiedDatabaseService();

  // Predict employee retention risk
  Future<Map<String, dynamic>> predictRetentionRisk(String employeeId, {String? organizationId}) async {
    try {
      final employee = await _database.getEmployeeById(employeeId);
      if (employee == null) {
        throw Exception('Employee not found');
      }
      
      if (organizationId != null && employee['organizationId'] != organizationId) {
        throw Exception('Unauthorized access to employee data');
      }

      final performances = await _database.getEmployeePerformances(employeeId);
      final attendances = await _database.getAttendanceByEmployee(employeeId);
      
      // Filter attendance for last 90 days safely
      final recentAttendances = attendances.where((a) {
         if (a['date'] == null) return false;
         try {
             return DateTime.parse(a['date'] as String).isAfter(DateTime.now().subtract(const Duration(days: 90)));
         } catch(e) { return false; }
      }).toList();

      double riskScore = 0.0;
      
      // Performance trend analysis
      if (performances.isNotEmpty) {
        final recentPerformance = (performances.first['rating'] as num?)?.toDouble() ?? 0.0;
        final sumPerformance = performances.map((p) => (p['rating'] as num?)?.toDouble() ?? 0.0).reduce((a, b) => a + b);
        final avgPerformance = sumPerformance / performances.length;
        if (recentPerformance < avgPerformance * 0.8) riskScore += 0.3;
      }

      // Attendance pattern analysis
      final absentDays = recentAttendances.where((a) => a['status'] == 'absent').length;
      final totalDays = recentAttendances.length;
      if (totalDays > 0) {
        final absentRate = absentDays / totalDays;
        if (absentRate > 0.15) riskScore += 0.4;
      }

      // Tenure analysis
      if (employee['joiningDate'] != null) {
         try {
           final joinDate = DateTime.parse(employee['joiningDate'] as String);
           final tenure = DateTime.now().difference(joinDate).inDays;
           if (tenure > 365 * 2 && tenure < 365 * 3) riskScore += 0.2;
           if (tenure > 365 * 5) riskScore += 0.1;
         } catch(e) {}
      }

      // Salary competitiveness
      final salary = (employee['salary'] as num?)?.toDouble() ?? 0.0;
      if (salary > 0 && salary < 50000) riskScore += 0.2;

      return {
        'riskScore': riskScore,
        'riskLevel': _getRiskLevel(riskScore),
        'factors': _getRiskFactors(riskScore, employee, performances, attendances),
        'recommendations': _getRetentionRecommendations(riskScore, employee),
      };
    } catch (e) {
      // Return a safe default instead of crashing dashboard
      return {
        'riskScore': 0.1,
        'riskLevel': 'Low',
        'factors': ['Insufficient data'],
        'recommendations': ['Gather more performance data'],
      };
    }
  }

  // 1. AI ACCURACY
  Future<double> calculateAIAccuracy(String? organizationId) async {
    if (organizationId == null) return 0.0;
    try {
       final db = await _database.database;
       final result = await db.rawQuery('''
         SELECT 
         (SUM(CASE WHEN ai_decision = hr_decision THEN 1 ELSE 0 END) * 100.0) / COUNT(*) AS accuracy
         FROM interviews
         WHERE organization_id = ?
       ''', [organizationId]);
       
       if (result.isNotEmpty && result.first['accuracy'] != null) {
          return (result.first['accuracy'] as num).toDouble();
       }
       return 0.0;
    } catch (e) {
       return 0.0; // Fallback or handle error
    }
  }
  
  // 2. ROI (RETURN ON INVESTMENT)
  Future<double> calculateROI(String? organizationId) async {
    if (organizationId == null) return 0.0;
    try {
       final db = await _database.database;
       final result = await db.rawQuery('''
         SELECT
         (SUM(revenue_generated) - SUM(salary_paid)) / SUM(salary_paid) AS roi
         FROM payroll_records
         WHERE organization_id = ?
       ''', [organizationId]);
       
       if (result.isNotEmpty && result.first['roi'] != null) {
          return (result.first['roi'] as num).toDouble() * 100.0; // Multiplying to return as percentage
       }
       return 0.0;
    } catch (e) {
       return 0.0;
    }
  }
  
  // 3. EMPLOYEE COUNT
  Future<int> getEmployeeCount(String? organizationId) async {
    if (organizationId == null) return 0;
    try {
       final db = await _database.database;
       final result = await db.rawQuery(
        'SELECT COUNT(*) as total FROM employees WHERE organization_id = ? AND status = \'active\'',
        [organizationId]
       );
       
       if (result.isNotEmpty && result.first['total'] != null) {
          return (result.first['total'] as num).toInt();
       }
       return 0;
    } catch (e) {
       return 0;
    }
  }

  // Predict optimal hiring time
  Future<Map<String, dynamic>> predictHiringNeeds(String department) async {
    try {
      final allEmployees = await _database.getAllEmployees();
      final departmentEmployees = allEmployees.where((e) => e['department'] == department).toList();
      
      final activeEmployees = departmentEmployees.where((e) => e['status'] == 'active').toList();
      final inactiveEmployees = departmentEmployees.where((e) => e['status'] == 'inactive').toList();
      
      final recentDepartures = inactiveEmployees.where((e) => 
          e['exitDate'] != null && 
          DateTime.parse(e['exitDate'] as String).isAfter(DateTime.now().subtract(const Duration(days: 365)))
      ).toList();

      final currentCount = activeEmployees.length;
      const optimalRatio = 1.15;
      
      final resignationRate = recentDepartures.length / 12.0;
      final predictedNeed = (currentCount * optimalRatio) + (resignationRate * 3);
      
      return {
        'currentCount': currentCount,
        'predictedNeed': predictedNeed.round(),
        'urgency': resignationRate > 2 ? 'high' : resignationRate > 1 ? 'medium' : 'low',
        'timeline': _getHiringTimeline(resignationRate),
      };
    } catch (e) {
      throw Exception('Failed to predict hiring needs: $e');
    }
  }

  // Performance trend analysis
  Future<List<Map<String, dynamic>>> analyzePerformanceTrends() async {
    try {
      final allEmployees = await _database.getAllEmployees();
      final Map<String, List<double>> departmentScores = {};
      
      for (var employee in allEmployees) {
        final employeeId = employee['id'] as String;
        final performances = await _database.getEmployeePerformances(employeeId);
        if (performances.isNotEmpty) {
          final avgScore = performances.map((p) => (p['rating'] as double? ?? 0.0)).reduce((a, b) => a + b) / performances.length;
          departmentScores.putIfAbsent(employee['department'] as String, () => []).add(avgScore);
        }
      }

      return departmentScores.entries.map((entry) {
        final avgScore = entry.value.reduce((a, b) => a + b) / entry.value.length;
        return {
          'department': entry.key,
          'averageScore': avgScore,
          'trend': avgScore > 3.5 ? 'improving' : avgScore < 2.5 ? 'declining' : 'stable',
          'employeeCount': entry.value.length,
        };
      }).toList();
    } catch (e) {
      throw Exception('Failed to analyze performance trends: $e');
    }
  }

  // Calculate Employee Satisfaction for an organization
  Future<double> getEmployeeSatisfaction(String? organizationId) async {
    try {
      final allEmployees = await _database.getAllEmployees();
      final orgEmployees = organizationId == null ? allEmployees : allEmployees.where((e) => e['organizationId'] == organizationId).toList();
      
      if (orgEmployees.isEmpty) return 0.0;
      
      double totalRating = 0.0;
      int ratingCount = 0;
      
      for (var emp in orgEmployees) {
        final empId = emp['id'] as String;
        final performances = await _database.getEmployeePerformances(empId);
        if (performances.isNotEmpty) {
           final latest = performances.first['rating'] as double? ?? 0.0;
           totalRating += latest;
           ratingCount++;
        }
      }
      
      if (ratingCount == 0) return 85.0; // Benchmark fallback
      // Normalize out of 5 to percentage
      return (totalRating / ratingCount / 5.0) * 100.0;
    } catch (e) {
      return 0.0;
    }
  }

  // Calculate overall Attrition Risk (number of high-risk employees)
  Future<int> getRetentionRiskCount(String? organizationId) async {
     try {
        final allEmployees = await _database.getAllEmployees();
        final orgEmployees = organizationId == null ? allEmployees : allEmployees.where((e) => e['organizationId'] == organizationId && e['status'] == 'active').toList();
        
        int highRiskCount = 0;
        for (var emp in orgEmployees) {
           final risk = await predictRetentionRisk(emp['id'] as String);
           if (risk['riskLevel'] == 'High') {
             highRiskCount++;
           }
        }
        return highRiskCount;
     } catch (e) {
        return 0;
     }
  }

  // 4. RISK SCORE (EMPLOYEE ATTRITION RISK)
  double calculateRiskScore(
     double leavesTaken,
     double allowedLeaves,
     double lateDays,
     double workingDays,
     double performanceRating
  ) {
     double leaveFactor = allowedLeaves > 0 ? leavesTaken / allowedLeaves : 0;
     double attendanceFactor = workingDays > 0 ? lateDays / workingDays : 0;
     double performanceFactor = 1 - (performanceRating / 5);

     double riskScore =
     (leaveFactor * 0.3) +
     (attendanceFactor * 0.3) +
     (performanceFactor * 0.4);

     return riskScore * 100;
  }

  // Helper methods
  String _getRiskLevel(double score) {
    if (score > 0.7) return 'High';
    if (score > 0.4) return 'Medium';
    return 'Low';
  }

  List<String> _getRiskFactors(double score, Map<String, dynamic> employee, List performances, List attendances) {
    final factors = <String>[];
    
    if (performances.isNotEmpty && (performances.first['rating'] as double? ?? 0.0) < 2.5) {
      factors.add('Recent poor performance');
    }
    
    final absentRate = attendances.where((a) => a['status'] == 'absent').length / attendances.length;
    if (absentRate > 0.15) {
      factors.add('High absenteeism rate');
    }
    
    final joinDate = DateTime.parse(employee['joiningDate'] as String);
    final tenure = DateTime.now().difference(joinDate).inDays;
    if (tenure > 365 * 2 && tenure < 365 * 3) {
      factors.add('Typical resignation period (2-3 years)');
    }
    
    return factors;
  }

  List<String> _getRetentionRecommendations(double score, Map<String, dynamic> employee) {
    final recommendations = <String>[];
    
    if (score > 0.5) {
      recommendations.add('Schedule one-on-one meeting');
      recommendations.add('Consider salary adjustment');
      recommendations.add('Provide additional training opportunities');
    }
    
    if (score > 0.7) {
      recommendations.add('Immediate intervention required');
      recommendations.add('Consider promotion or role change');
      recommendations.add('Conduct stay interview');
    }
    
    return recommendations;
  }

  String _getHiringTimeline(double resignationRate) {
    if (resignationRate > 2) return 'Within 2 weeks';
    if (resignationRate > 1) return 'Within 1 month';
    return 'Within 3 months';
  }
}
