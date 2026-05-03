import 'package:hr360/models/payslip.dart';
import 'package:hr360/services/employee_service.dart';
import 'package:hr360/services/unified_database_service.dart';
import 'package:hr360/utils/logger.dart';
import 'package:uuid/uuid.dart';

import 'package:hr360/models/salary_structure.dart';
import 'package:hr360/services/calculation_engine_service.dart';
import 'package:hr360/services/validation_service.dart';
import 'package:hr360/services/notification_service.dart';

class PayrollService {
  final UnifiedDatabaseService _dbService = UnifiedDatabaseService();
  final EmployeeService _employeeService = EmployeeService();
  final NotificationService _notificationService = NotificationService();
  final Uuid _uuid = const Uuid();

  Future<void> initialize() async {}

  Future<List<Map<String, dynamic>>> getPayrollByEmployee(String employeeId) async {
    try {
      final db = await _dbService.database;
      final results = await db.query(
        'payroll',
        where: 'employeeId = ?',
        whereArgs: [employeeId],
        orderBy: 'paymentDate DESC', 
      );
      if (results.isEmpty) return [];
      
      return results.where((r) => r.isNotEmpty).toList();
    } catch (e) {
      Logger.error('Error fetching payroll history', e);
      return [];
    }
  }
  
  Future<List<Payslip>> getPayslipsByEmployee(String employeeId) async {
    try {
      final payrolls = await getPayrollByEmployee(employeeId);
      return await Future.wait(payrolls.map((p) => _mapToPayslip(p)).toList());
    } catch (e) {
      Logger.error('Error mapping payslips', e);
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getAllPayroll() async {
    try {
      final db = await _dbService.database;
      final results = await db.query(
        'payroll',
        orderBy: 'paymentDate DESC', 
      );
      if (results.isEmpty) return [];
      
      return results.where((r) => r.isNotEmpty).toList();
    } catch (e) {
      Logger.error('Error fetching all payroll history', e);
      return [];
    }
  }

  Future<List<Payslip>> getAllPayslips() async {
    try {
      final payrolls = await getAllPayroll();
      return await Future.wait(payrolls.map((p) => _mapToPayslip(p)).toList());
    } catch (e) {
      Logger.error('Error mapping all payslips', e);
      return [];
    }
  }

  Future<Payslip> _mapToPayslip(Map<String, dynamic> p) async {
    final employeeId = p['employeeId'] as String;
    final employee = await _employeeService.getEmployeeById(employeeId);
    final db = await _dbService.database;
    
    final details = await db.query('payroll_details', where: 'payrollId = ?', whereArgs: [p['id']]);
    
    double getAmount(String name) {
      final items = details.where((d) => d['name'] == name);
      return items.isNotEmpty ? (items.first['amount'] as num).toDouble() : 0.0;
    }

    double totalAllowances = details.where((d) => d['type'] == 'EARNING' && d['name'] != 'Basic').fold(0.0, (sum, i) => sum + (i['amount'] as num).toDouble());

    final basicSalary = getAmount('Basic');
    final bonuses = (p['bonuses'] ?? 0.0) as double;

    return Payslip(
      id: p['id'] as String,
      employeeId: employeeId,
      employeeName: employee?.fullName ?? p['employeeName'] ?? 'Unknown',
      employeeEmail: employee?.email ?? p['employeeEmail'] ?? '',
      employeePosition: employee?.designation ?? p['employeePosition'] ?? '',
      department: employee?.department ?? p['department'] ?? '',
      payPeriodStart: DateTime.tryParse(p['payPeriodStart'] as String) ?? DateTime.now(),
      payPeriodEnd: DateTime.tryParse(p['payPeriodEnd'] as String) ?? DateTime.now(),
      paymentDate: DateTime.tryParse(p['paymentDate'] as String) ?? DateTime.now(),
      basicSalary: basicSalary > 0 ? basicSalary : ((p['salary'] ?? 0.0) as double),
      allowances: totalAllowances,
      overtime: getAmount('Overtime'),
      bonuses: bonuses,
      grossSalary: (p['salary'] ?? 0.0) as double,
      incomeTax: getAmount('Income Tax'),
      socialSecurity: getAmount('Provident Fund'), 
      otherDeductions: getAmount('Professional Tax') + getAmount('Other Deductions'), 
      netPay: (p['netPay'] ?? 0.0) as double,
      companyName: 'HR360 Corp',
      companyAddress: '123 Tech Park',
      companyLogo: 'assets/images/logo.png',
      status: p['status'] as String? ?? 'Paid',
    );
  }

  Future<void> generatePayslip({
      required String employeeId,
      // Renamed salary to basicSalary to match UI
      required double basicSalary, 
      double bonuses = 0.0,
      double deductions = 0.0,
      // Made netPay optional, calculated if missing
      double? netPay, 
      required DateTime payPeriodStart,
      required DateTime payPeriodEnd,
      required DateTime paymentDate,
      // Optional extra fields to satisfy UI calls
      String? employeeName,
      String? employeeEmail,
      String? employeePosition,
      String? department,
      double? allowances,
      double? overtime,
      double? incomeTax,
      double? socialSecurity,
      double? otherDeductions,
      String? companyName,
      String? companyAddress,
      String? companyLogo,
    }) async {
      
      final calculatedNetPay = netPay ?? (basicSalary + bonuses - deductions);

      await addPayrollRecord(
        employeeId: employeeId, 
        salary: basicSalary, 
        bonuses: bonuses,
        deductions: deductions, 
        netPay: calculatedNetPay, 
        payPeriodStart: payPeriodStart, 
        payPeriodEnd: payPeriodEnd, 
        paymentDate: paymentDate,
      );

      // Send Payslip Generation Notification
      await _notificationService.sendNotification(
        recipientId: employeeId,
        title: 'New Payslip Generated',
        message: 'Your payslip for the period ${payPeriodStart.toString().substring(0, 10)} to ${payPeriodEnd.toString().substring(0, 10)} has been generated and is ready to view.',
        type: 'Info',
      );
  }

  Future<void> addPayrollRecord({
    required String employeeId,
    required double salary,
    double bonuses = 0,
    double deductions = 0,
    required double netPay,
    required DateTime payPeriodStart,
    required DateTime payPeriodEnd,
    required DateTime paymentDate,
    String? organizationId,
  }) async {
    final payrollId = _uuid.v4();
    final now = DateTime.now().toIso8601String();

    final payrollData = {
      'id': payrollId,
      'employeeId': employeeId,
      'organizationId': organizationId,
      'organization_id': organizationId,
      'salary': salary,
      'bonuses': bonuses,
      'deductions': deductions,
      'netPay': netPay,
      'payPeriodStart': payPeriodStart.toIso8601String(),
      'payPeriodEnd': payPeriodEnd.toIso8601String(),
      'paymentDate': paymentDate.toIso8601String(),
      'status': 'Paid',
      'createdAt': now,
      'updatedAt': now,
    };

    try {
       final db = await _dbService.database;
       await db.insert('payroll', payrollData);
       
       // Send Payroll Generation Notification
       await _notificationService.sendNotification(
         recipientId: employeeId,
         title: 'Payroll Processed',
         message: 'Your payroll for the period ${payPeriodStart.toString().substring(0, 10)} to ${payPeriodEnd.toString().substring(0, 10)} has been processed successfully. Net Pay: \$${netPay.toStringAsFixed(2)}',
         type: 'Info',
       );
       
    } catch (e) {
      Logger.error('Error adding payroll record', e);
      throw e;
    }
  }
  
  // Reporting APIs
  Future<Map<String, dynamic>> generatePayrollReport({String? organizationId}) async {
    try {
      final db = await _dbService.database;
      List<Map<String, dynamic>> records;
      
      if (organizationId != null) {
        records = await db.query('payroll', where: 'organizationId = ? OR organization_id = ?', whereArgs: [organizationId, organizationId]);
      } else {
        records = await db.query('payroll');
      }
      
      double totalGrossSalary = 0.0;
      double totalNetPay = 0.0;
      double totalDeductions = 0.0;
      double totalBonuses = 0.0;

      for (var record in records) {
        totalGrossSalary += (record['salary'] as num?)?.toDouble() ?? 0.0;
        totalNetPay += (record['netPay'] as num?)?.toDouble() ?? 0.0;
        totalDeductions += (record['deductions'] as num?)?.toDouble() ?? 0.0;
        totalBonuses += (record['bonuses'] as num?)?.toDouble() ?? 0.0;
      }

      final totalRecords = records.length;
      final averageNetPay = totalRecords > 0 ? totalNetPay / totalRecords : 0.0;

      return {
        'totalRecords': totalRecords,
        'totalGrossSalary': totalGrossSalary,
        'totalNetPay': totalNetPay,
        'totalDeductions': totalDeductions,
        'totalBonuses': totalBonuses,
        'averageNetPay': averageNetPay,
        'reportGeneratedAt': DateTime.now().toIso8601String(),
      };
    } catch (e) {
      Logger.error('Error generating payroll report', e);
      return {
        'totalRecords': 0,
        'totalGrossSalary': 0.0,
        'totalNetPay': 0.0,
        'totalDeductions': 0.0,
        'totalBonuses': 0.0,
        'averageNetPay': 0.0,
        'reportGeneratedAt': DateTime.now().toIso8601String(),
      };
    }
  }
  
  Future<Map<String, dynamic>> generateEmployeePayrollReport(String employeeId) async {
    try {
      final db = await _dbService.database;
      final records = await db.query(
        'payroll',
        where: 'employeeId = ?',
        whereArgs: [employeeId],
      );
      
      double totalEarnings = 0.0;
      double totalDeductions = 0.0;
      double totalNetPay = 0.0;

      for (var record in records) {
        totalEarnings += (record['salary'] as num?)?.toDouble() ?? 0.0;
        totalDeductions += (record['deductions'] as num?)?.toDouble() ?? 0.0;
        totalNetPay += (record['netPay'] as num?)?.toDouble() ?? 0.0;
      }

      final totalPayrollRecords = records.length;
      final averageMonthlyPay = totalPayrollRecords > 0 ? totalNetPay / totalPayrollRecords : 0.0;

      return {
        'totalPayrollRecords': totalPayrollRecords,
        'totalEarnings': totalEarnings,
        'totalDeductions': totalDeductions,
        'totalNetPay': totalNetPay,
        'averageMonthlyPay': averageMonthlyPay,
        'reportGeneratedAt': DateTime.now().toIso8601String(),
      };
    } catch (e) {
      Logger.error('Error generating employee payroll report', e);
      return {
        'totalPayrollRecords': 0,
        'totalEarnings': 0.0,
        'totalDeductions': 0.0,
        'totalNetPay': 0.0,
        'averageMonthlyPay': 0.0,
        'reportGeneratedAt': DateTime.now().toIso8601String(),
      };
    }
  }
  
  Future<void> processPayroll({
    required String employeeId,
    String? employeeName,
    String? employeeEmail,
    String? employeePosition,
    String? department,
    double basicSalary = 0,
    double allowances = 0,
    double overtime = 0,
    double bonuses = 0,
    double otherDeductions = 0,
    required DateTime payPeriodStart,
    required DateTime payPeriodEnd,
    required DateTime paymentDate,
  }) async {
      final gross = basicSalary + allowances + overtime + bonuses;
      final deductions = otherDeductions;
      final netPay = gross - deductions;

      await addPayrollRecord(
        employeeId: employeeId,
        salary: basicSalary,
        bonuses: bonuses,
        deductions: deductions, 
        netPay: netPay, 
        payPeriodStart: payPeriodStart, 
        payPeriodEnd: payPeriodEnd, 
        paymentDate: paymentDate
      );
  }
  // --- Enhanced Payroll with Salary Structure ---

  Future<void> saveSalaryStructure(SalaryStructure structure) async {
    try {
      final db = await _dbService.database;
      
      // Check if exists
      final existing = await db.query(
        'salary_structures',
        where: 'employeeId = ?',
        whereArgs: [structure.employeeId],
      );

      if (existing.isNotEmpty) {
        await db.update(
          'salary_structures',
          structure.toJson(),
          where: 'employeeId = ?',
          whereArgs: [structure.employeeId],
        );
      } else {
        await db.insert('salary_structures', structure.toJson());
      }
      Logger.info('Salary structure saved for ${structure.employeeId}');
    } catch (e) {
      Logger.error('Error saving salary structure', e);
      rethrow;
    }
  }

  Future<SalaryStructure?> getSalaryStructure(String employeeId) async {
    try {
      final db = await _dbService.database;
      final maps = await db.query(
        'salary_structures',
        where: 'employeeId = ?',
        whereArgs: [employeeId],
      );
      if (maps.isEmpty) return null;
      return SalaryStructure.fromJson(maps.first);
    } catch (e) {
      Logger.error('Error fetching salary structure', e);
      return null;
    }
  }

  /// Calculates and processes payroll based on the stored Salary Structure
  /// Automatically computes net pay, deductions, etc.
  Future<void> runPayrollForEmployee(String employeeId, DateTime paymentDate) async {
    try {
      final structure = await getSalaryStructure(employeeId);
      if (structure == null) {
        throw Exception('Salary structure not found for employee $employeeId');
      }

      final payPeriodStart = DateTime(paymentDate.year, paymentDate.month, 1);
      final payPeriodEnd = DateTime(paymentDate.year, paymentDate.month + 1, 0);

      // TODO: Integrate Attendance Service to check for Loss of Pay (LOP)
      // double lopDeduction = await _attendanceService.calculateLOP(employeeId, payPeriodStart, payPeriodEnd);
      double lopDeduction = 0.0; 

      final totalDeductions = structure.totalDeductions + lopDeduction;
      final netPay = structure.grossSalary - totalDeductions;

      await addPayrollRecord(
        employeeId: employeeId,
        salary: structure.basicSalary,
        bonuses: 0.0, // Bonuses can be added separately
        deductions: totalDeductions,
        netPay: netPay,
        payPeriodStart: payPeriodStart,
        payPeriodEnd: payPeriodEnd,
        paymentDate: paymentDate,
      );

      Logger.info('Payroll processed for $employeeId');
    } catch (e) {
      Logger.error('Error processing payroll', e);
      rethrow;
    }
  }
  // --- Calculation Engine Integration ---

  final CalculationEngineService _calcEngine = CalculationEngineService();

  /// Corporate grade payroll processing using Calculation Engine
  Future<void> runCorporatePayroll({
    required String employeeId,
    required int month, // 1-12
    required int year,
    double? lopDays, // Option to override
  }) async {
    try {
      // Validation Middleware
      await ValidationService().validatePayrollProcessing(
        employeeId: employeeId, 
        month: month, 
        year: year
      );

      // Use Engine for Calculation
      final calculation = await _calcEngine.calculatePayroll(employeeId, month, year);

      final db = await _dbService.database;
      final payrollId = _uuid.v4();
      
      final netPay = calculation['netPay'] as double;
      final gross = calculation['gross'] as double;
      final totalDed = calculation['totalDeductions'] as double;
      
      final periodStart = DateTime(year, month, 1).toIso8601String();
      final periodEnd = DateTime(year, month + 1, 0).toIso8601String();

      // Save Summary
      await db.insert('payroll', {
        'id': payrollId,
        'employeeId': employeeId,
        'salary': gross,
        'bonuses': 0.0, 
        'deductions': totalDed,
        'netPay': netPay,
        'payPeriodStart': periodStart,
        'payPeriodEnd': periodEnd,
        'paymentDate': DateTime.now().toIso8601String(),
        'status': 'Processed',
        'createdAt': DateTime.now().toIso8601String(),
        'updatedAt': DateTime.now().toIso8601String(),
      });

      // Helper to save details
      Future<void> saveDetail(String type, String name, dynamic value) async {
        await db.insert('payroll_details', {
          'id': _uuid.v4(),
          'payrollId': payrollId,
          'type': type,
          'name': name,
          'amount': value is double ? value : (value as num).toDouble(),
          'createdAt': DateTime.now().toIso8601String(),
        });
      }

      // Save Earnings
      final earnings = calculation['earnings'] as Map<String, double>;
      for (var entry in earnings.entries) {
        await saveDetail('EARNING', entry.key, entry.value);
      }

      // Save Deductions
      final deductions = calculation['deductions'] as Map<String, double>;
      for (var entry in deductions.entries) {
        await saveDetail('DEDUCTION', entry.key, entry.value);
      }
      
      Logger.info('Corporate payroll processed via Engine for $employeeId. Net: $netPay');
    } catch (e) {
      Logger.error('Error in corporate payroll', e);
      rethrow;
    }
  }
}
