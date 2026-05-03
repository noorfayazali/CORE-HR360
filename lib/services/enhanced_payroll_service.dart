import 'package:hr360/services/tax_calculation_service.dart';
import 'package:hr360/services/deduction_service.dart';
import 'package:hr360/services/allowance_service.dart';
import 'package:hr360/services/unified_database_service.dart';
import 'package:hr360/utils/logger.dart';
import 'package:sqflite/sqflite.dart';
import 'package:hr360/models/user.dart';

enum PayrollStatus {
  draft,
  processing,
  completed,
  failed,
  reversed,
}

enum PayrollFrequency {
  weekly,
  biWeekly,
  semiMonthly,
  monthly,
  quarterly,
  annually,
}

class PayrollPeriod {
  final DateTime startDate;
  final DateTime endDate;
  final PayrollFrequency frequency;

  PayrollPeriod({
    required this.startDate,
    required this.endDate,
    required this.frequency,
  });

  Map<String, dynamic> toJson() => {
        'startDate': startDate.toIso8601String(),
        'endDate': endDate.toIso8601String(),
        'frequency': frequency.name,
      };

  factory PayrollPeriod.fromJson(Map<String, dynamic> json) => PayrollPeriod(
        startDate: DateTime.parse(json['startDate']),
        endDate: DateTime.parse(json['endDate']),
        frequency: PayrollFrequency.values.firstWhere(
          (e) => e.name == json['frequency'],
          orElse: () => PayrollFrequency.monthly,
        ),
      );
}

class PayrollRecord {
  final String id;
  final String employeeId;
  final PayrollPeriod period;
  final double basicSalary;
  final Map<String, double> allowances;
  final Map<String, double> deductions;
  final Map<String, double> taxes;
  final double grossPay;
  final double netPay;
  final PayrollStatus status;
  final DateTime processedAt;
  final String? notes;

  PayrollRecord({
    required this.id,
    required this.employeeId,
    required this.period,
    required this.basicSalary,
    required this.allowances,
    required this.deductions,
    required this.taxes,
    required this.grossPay,
    required this.netPay,
    required this.status,
    required this.processedAt,
    this.notes,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'employeeId': employeeId,
        'period': period.toJson(),
        'basicSalary': basicSalary,
        'allowances': allowances,
        'deductions': deductions,
        'taxes': taxes,
        'grossPay': grossPay,
        'netPay': netPay,
        'status': status.name,
        'processedAt': processedAt.toIso8601String(),
        'notes': notes,
      };

  factory PayrollRecord.fromJson(Map<String, dynamic> json) => PayrollRecord(
        id: json['id'],
        employeeId: json['employeeId'],
        period: PayrollPeriod.fromJson(json['period']),
        basicSalary: (json['basicSalary'] as num).toDouble(),
        allowances: Map<String, double>.from(json['allowances']),
        deductions: Map<String, double>.from(json['deductions']),
        taxes: Map<String, double>.from(json['taxes']),
        grossPay: (json['grossPay'] as num).toDouble(),
        netPay: (json['netPay'] as num).toDouble(),
        status: PayrollStatus.values.firstWhere(
          (e) => e.name == json['status'],
          orElse: () => PayrollStatus.draft,
        ),
        processedAt: DateTime.parse(json['processedAt']),
        notes: json['notes'],
      );
}

class EnhancedPayrollService {
  final UnifiedDatabaseService _dbService = UnifiedDatabaseService();
  final TaxCalculationService _taxService = TaxCalculationService();
  final DeductionService _deductionService = DeductionService();
  final AllowanceService _allowanceService = AllowanceService();

  Future<void> initialize() async {
    try {
      await _dbService.ensureReady();
      await _taxService.initialize();
      await _deductionService.initialize();
      await _allowanceService.initialize();

      // Create payroll records table
      await _dbService.db.execute('''
        CREATE TABLE IF NOT EXISTS payroll_records (
          id TEXT PRIMARY KEY,
          employeeId TEXT NOT NULL,
          period_start TEXT NOT NULL,
          period_end TEXT NOT NULL,
          frequency TEXT NOT NULL,
          basicSalary REAL NOT NULL,
          allowances TEXT NOT NULL,
          deductions TEXT NOT NULL,
          taxes TEXT NOT NULL,
          grossPay REAL NOT NULL,
          netPay REAL NOT NULL,
          status TEXT NOT NULL,
          processedAt TEXT NOT NULL,
          notes TEXT,
          created_at TEXT DEFAULT CURRENT_TIMESTAMP,
          updated_at TEXT DEFAULT CURRENT_TIMESTAMP,
          FOREIGN KEY (employeeId) REFERENCES employees (id)
        )
      ''');

      // Create payroll settings table
      await _dbService.db.execute('''
        CREATE TABLE IF NOT EXISTS payroll_settings (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          key TEXT NOT NULL UNIQUE,
          value TEXT NOT NULL,
          description TEXT,
          created_at TEXT DEFAULT CURRENT_TIMESTAMP,
          updated_at TEXT DEFAULT CURRENT_TIMESTAMP
        )
      ''');

      // Seed default payroll settings
      await _seedDefaultSettings();
    } catch (e) {
      Logger.error('Error initializing enhanced payroll service: $e');
    }
  }

  Future<void> _seedDefaultSettings() async {
    final existingSettings = await _dbService.db.query('payroll_settings');
    if (existingSettings.isEmpty) {
      final defaultSettings = [
        {
          'key': 'payroll_frequency',
          'value': 'monthly',
          'description': 'Default payroll processing frequency',
        },
        {
          'key': 'overtime_rate_multiplier',
          'value': '1.5',
          'description': 'Overtime rate multiplier (1.5x for regular overtime)',
        },
        {
          'key': 'double_overtime_rate_multiplier',
          'value': '2.0',
          'description': 'Double overtime rate multiplier (2.0x for holiday/weekend)',
        },
        {
          'key': 'tax_year',
          'value': '2023',
          'description': 'Current tax year for calculations',
        },
      ];

      for (var setting in defaultSettings) {
        await _dbService.db.insert('payroll_settings', setting);
      }
    }
  }

  Future<Map<String, dynamic>> calculatePayroll({
    required String employeeId,
    required double basicSalary,
    required PayrollPeriod period,
    int allowances = 1, // W-4 allowances
  }) async {
    try {
      // Calculate allowances
      final allowanceResult = await _allowanceService.calculateAllowances(
        employeeId: employeeId,
        basicSalary: basicSalary,
      );

      // Calculate gross pay (basic salary + all allowances)
      final totalAllowances = allowanceResult['totalAllowances'] as double;
      final grossPay = basicSalary + totalAllowances;

      // Calculate taxes
      final taxes = await _taxService.calculateAllTaxes(grossPay, allowances);

      // Calculate deductions
      final deductionResult = await _deductionService.calculateDeductions(
        employeeId: employeeId,
        grossIncome: grossPay,
        taxes: taxes,
      );

      final totalPreTaxDeductions = deductionResult['totalPreTaxDeductions'] as double;
      final netPay = deductionResult['netPay'] as double;

      return {
        'basicSalary': basicSalary,
        'allowances': allowanceResult,
        'grossPay': grossPay,
        'taxes': taxes,
        'deductions': deductionResult,
        'netPay': netPay,
        'period': period.toJson(),
        'calculationBreakdown': {
          'preTaxIncome': grossPay - totalPreTaxDeductions,
          'taxableIncome': grossPay - totalPreTaxDeductions,
          'postTaxIncome': grossPay - totalPreTaxDeductions - taxes['totalTax']!,
          'finalNetPay': netPay,
        },
      };
    } catch (e) {
      Logger.error('Error calculating payroll for employee $employeeId: $e');
      rethrow;
    }
  }

  Future<String> processPayroll({
    required String employeeId,
    required double basicSalary,
    required PayrollPeriod period,
    int allowances = 1,
    String? notes,
  }) async {
    try {
      final payrollId = DateTime.now().millisecondsSinceEpoch.toString();

      // Calculate payroll
      final calculation = await calculatePayroll(
        employeeId: employeeId,
        basicSalary: basicSalary,
        period: period,
        allowances: allowances,
      );

      // Create payroll record
      final record = PayrollRecord(
        id: payrollId,
        employeeId: employeeId,
        period: period,
        basicSalary: basicSalary,
        allowances: (calculation['allowances'] as Map<String, dynamic>)['taxableAllowances'] as Map<String, double>,
        deductions: (calculation['deductions'] as Map<String, dynamic>)['preTaxDeductions'] as Map<String, double>,
        taxes: calculation['taxes'] as Map<String, double>,
        grossPay: calculation['grossPay'] as double,
        netPay: calculation['netPay'] as double,
        status: PayrollStatus.completed,
        processedAt: DateTime.now(),
        notes: notes,
      );

      // Save to database
      await _dbService.db.insert('payroll_records', {
        'id': record.id,
        'employeeId': record.employeeId,
        'period_start': record.period.startDate.toIso8601String(),
        'period_end': record.period.endDate.toIso8601String(),
        'frequency': record.period.frequency.name,
        'basicSalary': record.basicSalary,
        'allowances': _mapToJsonString(record.allowances),
        'deductions': _mapToJsonString(record.deductions),
        'taxes': _mapToJsonString(record.taxes),
        'grossPay': record.grossPay,
        'netPay': record.netPay,
        'status': record.status.name,
        'processedAt': record.processedAt.toIso8601String(),
        'notes': record.notes,
      });

      return payrollId;
    } catch (e) {
      Logger.error('Error processing payroll for employee $employeeId: $e');
      rethrow;
    }
  }

  String _mapToJsonString(Map<String, double> map) {
    return map.entries.map((e) => '"${e.key}":${e.value}').join(',');
  }

  Map<String, double> _jsonStringToMap(String jsonString) {
    final entries = jsonString.split(',');
    final map = <String, double>{};
    for (var entry in entries) {
      final parts = entry.split(':');
      if (parts.length == 2) {
        final key = parts[0].replaceAll('"', '').trim();
        final value = double.parse(parts[1]);
        map[key] = value;
      }
    }
    return map;
  }

  Future<List<PayrollRecord>> getEmployeePayrollHistory(String employeeId, {int limit = 12}) async {
    final records = await _dbService.db.query(
      'payroll_records',
      where: 'employeeId = ?',
      whereArgs: [employeeId],
      orderBy: 'processedAt DESC',
      limit: limit,
    );

    return records.map((record) {
      return PayrollRecord(
        id: record['id'] as String,
        employeeId: record['employeeId'] as String,
        period: PayrollPeriod(
          startDate: DateTime.parse(record['period_start'] as String),
          endDate: DateTime.parse(record['period_end'] as String),
          frequency: PayrollFrequency.values.firstWhere(
            (e) => e.name == record['frequency'],
            orElse: () => PayrollFrequency.monthly,
          ),
        ),
        basicSalary: (record['basicSalary'] as num).toDouble(),
        allowances: _jsonStringToMap(record['allowances'] as String),
        deductions: _jsonStringToMap(record['deductions'] as String),
        taxes: _jsonStringToMap(record['taxes'] as String),
        grossPay: (record['grossPay'] as num).toDouble(),
        netPay: (record['netPay'] as num).toDouble(),
        status: PayrollStatus.values.firstWhere(
          (e) => e.name == record['status'],
          orElse: () => PayrollStatus.completed,
        ),
        processedAt: DateTime.parse(record['processedAt'] as String),
        notes: record['notes'] as String?,
      );
    }).toList();
  }

  Future<PayrollRecord?> getPayrollRecord(String payrollId) async {
    final records = await _dbService.db.query(
      'payroll_records',
      where: 'id = ?',
      whereArgs: [payrollId],
    );

    if (records.isNotEmpty) {
      final record = records.first;
      return PayrollRecord(
        id: record['id'] as String,
        employeeId: record['employeeId'] as String,
        period: PayrollPeriod(
          startDate: DateTime.parse(record['period_start'] as String),
          endDate: DateTime.parse(record['period_end'] as String),
          frequency: PayrollFrequency.values.firstWhere(
            (e) => e.name == record['frequency'],
            orElse: () => PayrollFrequency.monthly,
          ),
        ),
        basicSalary: (record['basicSalary'] as num).toDouble(),
        allowances: _jsonStringToMap(record['allowances'] as String),
        deductions: _jsonStringToMap(record['deductions'] as String),
        taxes: _jsonStringToMap(record['taxes'] as String),
        grossPay: (record['grossPay'] as num).toDouble(),
        netPay: (record['netPay'] as num).toDouble(),
        status: PayrollStatus.values.firstWhere(
          (e) => e.name == record['status'],
          orElse: () => PayrollStatus.completed,
        ),
        processedAt: DateTime.parse(record['processedAt'] as String),
        notes: record['notes'] as String?,
      );
    }
    return null;
  }

  Future<void> updatePayrollStatus(String payrollId, PayrollStatus status, {String? notes}) async {
    await _dbService.db.update(
      'payroll_records',
      {
        'status': status.name,
        'notes': notes,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [payrollId],
    );
  }

  Future<Map<String, dynamic>> getPayrollSummary(DateTime startDate, DateTime endDate) async {
    final summary = await _dbService.db.rawQuery('''
      SELECT 
        COUNT(*) as totalRecords,
        SUM(grossPay) as totalGrossPay,
        SUM(netPay) as totalNetPay,
        SUM(taxes) as totalTaxes,
        AVG(netPay) as averageNetPay
      FROM payroll_records
      WHERE processedAt BETWEEN ? AND ?
        AND status = 'completed'
    ''', [startDate.toIso8601String(), endDate.toIso8601String()]);

    if (summary.isNotEmpty) {
      return {
        'totalRecords': summary.first['totalRecords'],
        'totalGrossPay': summary.first['totalGrossPay'],
        'totalNetPay': summary.first['totalNetPay'],
        'totalTaxes': summary.first['totalTaxes'],
        'averageNetPay': summary.first['averageNetPay'],
      };
    }

    return {
      'totalRecords': 0,
      'totalGrossPay': 0.0,
      'totalNetPay': 0.0,
      'totalTaxes': 0.0,
      'averageNetPay': 0.0,
    };
  }

  Future<double> calculateOvertimePay({
    required double hourlyRate,
    required double overtimeHours,
    required bool isDoubleOvertime,
  }) async {
    final settings = await _getOvertimeSettings();
    final multiplier = isDoubleOvertime 
        ? settings['double_overtime_rate_multiplier'] ?? 2.0
        : settings['overtime_rate_multiplier'] ?? 1.5;
    
    return hourlyRate * multiplier * overtimeHours;
  }

  Future<Map<String, double>> _getOvertimeSettings() async {
    final settings = await _dbService.db.query('payroll_settings');
    final result = <String, double>{};

    for (var setting in settings) {
      if (setting['key'] == 'overtime_rate_multiplier' || 
          setting['key'] == 'double_overtime_rate_multiplier') {
        result[setting['key'] as String] = double.parse(setting['value'] as String);
      }
    }

    return result;
  }

  Future<void> updatePayrollSetting(String key, String value, {String? description}) async {
    await _dbService.db.insert(
      'payroll_settings',
      {
        'key': key,
        'value': value,
        'description': description,
        'updated_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Map<String, String>> getAllPayrollSettings() async {
    final settings = await _dbService.db.query('payroll_settings');
    final result = <String, String>{};

    for (var setting in settings) {
      result[setting['key'] as String] = setting['value'] as String;
    }

    return result;
  }

  // Fulfills exact constraints for employees generating payslips
  Future<List<Map<String, dynamic>>> getEmployeePayslips(User currentUser) async {
    final db = _dbService.db;
    return await db.rawQuery(
      'SELECT * FROM payslips WHERE employee_id = ? AND organization_id = ?',
      [currentUser.id, currentUser.organizationId]
    );
  }

  // Role check constraint for payroll generation
  Future<void> generateEmployeePayroll(User currentUser, {
    required String employeeId, 
    required double basicSalary, 
    required PayrollPeriod period,
    int allowances = 1,
    String? notes,
  }) async {
    if (currentUser.role != UserRole.hr && currentUser.role != UserRole.admin) {
      throw Exception('Unauthorized: Only HR or Admin can generate payroll.');
    }
    
    await processPayroll(
      employeeId: employeeId, 
      basicSalary: basicSalary, 
      period: period, 
      allowances: allowances, 
      notes: notes,
    );
  }
}
