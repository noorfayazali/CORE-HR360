import 'package:hr360/services/unified_database_service.dart';
import 'package:hr360/utils/logger.dart';

enum DeductionType {
  preTax,
  postTax,
  statutory,
  voluntary,
}

enum DeductionCalculationType {
  percentage,
  fixedAmount,
  tiered,
  custom,
}

class DeductionRule {
  final String id;
  final String name;
  final String description;
  final DeductionType type;
  final DeductionCalculationType calculationType;
  final double value; // Percentage or fixed amount
  final double? minAmount;
  final double? maxAmount;
  final bool isActive;
  final DateTime effectiveDate;
  final DateTime? expirationDate;
  final Map<String, dynamic>? eligibilityCriteria;
  final int priority;

  DeductionRule({
    required this.id,
    required this.name,
    required this.description,
    required this.type,
    required this.calculationType,
    required this.value,
    this.minAmount,
    this.maxAmount,
    required this.isActive,
    required this.effectiveDate,
    this.expirationDate,
    this.eligibilityCriteria,
    this.priority = 0,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'type': type.name,
        'calculationType': calculationType.name,
        'value': value,
        'minAmount': minAmount,
        'maxAmount': maxAmount,
        'isActive': isActive ? 1 : 0, // Convert bool to int for SQLite
        'effectiveDate': effectiveDate.toIso8601String(),
        'expirationDate': expirationDate?.toIso8601String(),
        'eligibilityCriteria': eligibilityCriteria,
        'priority': priority,
      };

  factory DeductionRule.fromJson(Map<String, dynamic> json) => DeductionRule(
        id: json['id'],
        name: json['name'],
        description: json['description'],
        type: DeductionType.values.firstWhere(
          (e) => e.name == json['type'],
          orElse: () => DeductionType.voluntary,
        ),
        calculationType: DeductionCalculationType.values.firstWhere(
          (e) => e.name == json['calculationType'],
          orElse: () => DeductionCalculationType.fixedAmount,
        ),
        value: (json['value'] as num).toDouble(),
        minAmount: json['minAmount'] != null ? (json['minAmount'] as num).toDouble() : null,
        maxAmount: json['maxAmount'] != null ? (json['maxAmount'] as num).toDouble() : null,
        isActive: json['isActive'] == 1 || json['isActive'] == true, // Handle both int and bool
        effectiveDate: DateTime.parse(json['effectiveDate']),
        expirationDate: json['expirationDate'] != null ? DateTime.parse(json['expirationDate']) : null,
        eligibilityCriteria: json['eligibilityCriteria'] != null 
            ? Map<String, dynamic>.from(json['eligibilityCriteria'])
            : null,
        priority: json['priority'] ?? 0,
      );
}

class DeductionService {
  final UnifiedDatabaseService _dbService = UnifiedDatabaseService();

  Future<void> initialize() async {
    try {
      await _dbService.ensureReady();
      
      // Create deduction rules table
      await _dbService.db.execute('''
        CREATE TABLE IF NOT EXISTS deduction_rules (
          id TEXT PRIMARY KEY,
          name TEXT NOT NULL,
          description TEXT,
          type TEXT NOT NULL,
          calculationType TEXT NOT NULL,
          value REAL NOT NULL,
          minAmount REAL,
          maxAmount REAL,
          isActive INTEGER NOT NULL,
          effectiveDate TEXT NOT NULL,
          expirationDate TEXT,
          eligibilityCriteria TEXT,
          priority INTEGER DEFAULT 0,
          created_at TEXT DEFAULT CURRENT_TIMESTAMP,
          updated_at TEXT DEFAULT CURRENT_TIMESTAMP
        )
      ''');

      // Create employee deductions table
      await _dbService.db.execute('''
        CREATE TABLE IF NOT EXISTS employee_deductions (
          id TEXT PRIMARY KEY,
          employeeId TEXT NOT NULL,
          deductionRuleId TEXT NOT NULL,
          amount REAL NOT NULL,
          isActive INTEGER NOT NULL,
          startDate TEXT NOT NULL,
          endDate TEXT,
          notes TEXT,
          created_at TEXT DEFAULT CURRENT_TIMESTAMP,
          updated_at TEXT DEFAULT CURRENT_TIMESTAMP,
          FOREIGN KEY (deductionRuleId) REFERENCES deduction_rules (id),
          FOREIGN KEY (employeeId) REFERENCES employees (id)
        )
      ''');

      // Seed default deduction rules
      await _seedDefaultDeductionRules();
    } catch (e) {
      Logger.error('Error initializing deduction service: $e');
    }
  }

  Future<void> _seedDefaultDeductionRules() async {
    final existingRules = await _dbService.db.query('deduction_rules');
    if (existingRules.isEmpty) {
      final defaultRules = [
        {
          'id': '401k_pre_tax',
          'name': '401(k) Pre-Tax Contribution',
          'description': 'Pre-tax retirement savings contribution',
          'type': DeductionType.preTax.name,
          'calculationType': DeductionCalculationType.percentage.name,
          'value': 0.06, // 6% default
          'minAmount': 0,
          'maxAmount': 22500, // 2023 limit
          'isActive': 1, // Use 1 for true (SQLite boolean)
          'effectiveDate': DateTime(2023, 1, 1).toIso8601String(),
          'priority': 1,
        },
        {
          'id': 'health_insurance_pre',
          'name': 'Health Insurance (Pre-Tax)',
          'description': 'Pre-tax health insurance premium',
          'type': DeductionType.preTax.name,
          'calculationType': DeductionCalculationType.fixedAmount.name,
          'value': 200.0, // Monthly premium
          'isActive': 1, // Use 1 for true (SQLite boolean)
          'effectiveDate': DateTime(2023, 1, 1).toIso8601String(),
          'priority': 2,
        },
        {
          'id': 'roth_401k_post',
          'name': 'Roth 401(k) Contribution',
          'description': 'Post-tax retirement savings contribution',
          'type': DeductionType.postTax.name,
          'calculationType': DeductionCalculationType.percentage.name,
          'value': 0.03, // 3% default
          'minAmount': 0,
          'maxAmount': 22500, // 2023 limit
          'isActive': 1, // Use 1 for true (SQLite boolean)
          'effectiveDate': DateTime(2023, 1, 1).toIso8601String(),
          'priority': 3,
        },
        {
          'id': 'union_dues',
          'name': 'Union Dues',
          'description': 'Monthly union membership dues',
          'type': DeductionType.postTax.name,
          'calculationType': DeductionCalculationType.fixedAmount.name,
          'value': 50.0,
          'isActive': 1, // Use 1 for true (SQLite boolean)
          'effectiveDate': DateTime(2023, 1, 1).toIso8601String(),
          'priority': 4,
        },
      ];

      for (var rule in defaultRules) {
        await _dbService.db.insert('deduction_rules', rule);
      }
    }
  }

  Future<String> addDeductionRule(DeductionRule rule) async {
    final result = await _dbService.db.insert('deduction_rules', rule.toJson());
    return result.toString();
  }

  Future<void> updateDeductionRule(String id, Map<String, dynamic> updates) async {
    await _dbService.db.update(
      'deduction_rules',
      {...updates, 'updated_at': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteDeductionRule(String id) async {
    await _dbService.db.delete(
      'deduction_rules',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<DeductionRule>> getAllDeductionRules({bool activeOnly = true}) async {
    final whereClause = activeOnly ? 'WHERE isActive = 1' : '';
    final rules = await _dbService.db.rawQuery('''
      SELECT * FROM deduction_rules 
      $whereClause 
      ORDER BY priority ASC, name ASC
    ''');

    return rules.map((rule) => DeductionRule.fromJson(rule)).toList();
  }

  Future<DeductionRule?> getDeductionRule(String id) async {
    final rules = await _dbService.db.query(
      'deduction_rules',
      where: 'id = ?',
      whereArgs: [id],
    );

    if (rules.isNotEmpty) {
      return DeductionRule.fromJson(rules.first);
    }
    return null;
  }

  Future<String> addEmployeeDeduction({
    required String employeeId,
    required String deductionRuleId,
    required double amount,
    required DateTime startDate,
    DateTime? endDate,
    String? notes,
  }) async {
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    
    final result = await _dbService.db.insert('employee_deductions', {
      'id': id,
      'employeeId': employeeId,
      'deductionRuleId': deductionRuleId,
      'amount': amount,
      'isActive': 1, // Use 1 for true (SQLite boolean)
      'startDate': startDate.toIso8601String(),
      'endDate': endDate?.toIso8601String(),
      'notes': notes,
    });

    return result.toString();
  }

  Future<List<Map<String, dynamic>>> getEmployeeDeductions(String employeeId, {bool activeOnly = true}) async {
    final whereClause = activeOnly ? 'AND ed.isActive = 1' : '';
    final deductions = await _dbService.db.rawQuery('''
      SELECT 
        ed.*,
        dr.name as deductionName,
        dr.type as deductionType,
        dr.calculationType,
        dr.value as ruleValue
      FROM employee_deductions ed
      JOIN deduction_rules dr ON ed.deductionRuleId = dr.id
      WHERE ed.employeeId = ? $whereClause
      ORDER BY dr.priority ASC, dr.name ASC
    ''', [employeeId]);

    return deductions;
  }

  Future<void> updateEmployeeDeduction(String id, Map<String, dynamic> updates) async {
    await _dbService.db.update(
      'employee_deductions',
      {...updates, 'updated_at': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deactivateEmployeeDeduction(String id) async {
    await _dbService.db.update(
      'employee_deductions',
      {'isActive': 0, 'endDate': DateTime.now().toIso8601String()}, // Use 0 for false (SQLite boolean)
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<Map<String, dynamic>> calculateDeductions({
    required String employeeId,
    required double grossIncome,
    required Map<String, double> taxes,
  }) async {
    final employeeDeductions = await getEmployeeDeductions(employeeId);
    final preTaxDeductions = <String, double>{};
    final postTaxDeductions = <String, double>{};

    double totalPreTaxDeductions = 0;
    double totalPostTaxDeductions = 0;

    for (var deduction in employeeDeductions) {
      final rule = await getDeductionRule(deduction['deductionRuleId']);
      if (rule == null) continue;

      double amount = _calculateDeductionAmount(
        rule: rule,
        configuredAmount: (deduction['amount'] as num).toDouble(),
        grossIncome: grossIncome,
        taxableIncome: grossIncome - totalPreTaxDeductions,
      );

      if (rule.type == DeductionType.preTax) {
        preTaxDeductions[rule.name] = amount;
        totalPreTaxDeductions += amount;
      } else {
        postTaxDeductions[rule.name] = amount;
        totalPostTaxDeductions += amount;
      }
    }

    return {
      'preTaxDeductions': preTaxDeductions,
      'postTaxDeductions': postTaxDeductions,
      'totalPreTaxDeductions': totalPreTaxDeductions,
      'totalPostTaxDeductions': totalPostTaxDeductions,
      'taxableIncome': grossIncome - totalPreTaxDeductions,
      'netPay': (grossIncome - totalPreTaxDeductions - taxes['totalTax']! - totalPostTaxDeductions),
    };
  }

  double _calculateDeductionAmount({
    required DeductionRule rule,
    required double configuredAmount,
    required double grossIncome,
    required double taxableIncome,
  }) {
    switch (rule.calculationType) {
      case DeductionCalculationType.percentage:
        final amount = taxableIncome * rule.value;
        return _applyLimits(amount, rule);
      case DeductionCalculationType.fixedAmount:
        return _applyLimits(configuredAmount, rule);
      case DeductionCalculationType.tiered:
        // Implement tiered calculation logic here
        return _applyLimits(configuredAmount, rule);
      case DeductionCalculationType.custom:
        // Implement custom calculation logic here
        return _applyLimits(configuredAmount, rule);
    }
  }

  double _applyLimits(double amount, DeductionRule rule) {
    if (rule.minAmount != null && amount < rule.minAmount!) {
      return rule.minAmount!;
    }
    if (rule.maxAmount != null && amount > rule.maxAmount!) {
      return rule.maxAmount!;
    }
    return amount;
  }

  Future<bool> isEmployeeEligible(String employeeId, DeductionRule rule) async {
    if (rule.eligibilityCriteria == null) return true;

    // Implement eligibility checking based on criteria
    // This could check department, employment status, tenure, etc.
    // For now, return true as a placeholder
    return true;
  }

  Future<List<Map<String, dynamic>>> getDeductionHistory(String employeeId, {int months = 12}) async {
    final cutoffDate = DateTime.now().subtract(Duration(days: 30 * months));
    
    final history = await _dbService.db.rawQuery('''
      SELECT 
        ed.*,
        dr.name as deductionName,
        dr.type as deductionType
      FROM employee_deductions ed
      JOIN deduction_rules dr ON ed.deductionRuleId = dr.id
      WHERE ed.employeeId = ? AND ed.startDate >= ?
      ORDER BY ed.startDate DESC
    ''', [employeeId, cutoffDate.toIso8601String()]);

    return history;
  }
}
