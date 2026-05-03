import 'package:hr360/services/unified_database_service.dart';
import 'package:hr360/utils/logger.dart';

enum AllowanceType {
  housing,
  transportation,
  meal,
  communication,
  medical,
  education,
  travel,
  other,
}

enum AllowanceCalculationType {
  fixedAmount,
  percentage,
  tiered,
  custom,
}

class AllowanceRule {
  final String id;
  final String name;
  final String description;
  final AllowanceType type;
  final AllowanceCalculationType calculationType;
  final double value; // Fixed amount or percentage
  final double? minAmount;
  final double? maxAmount;
  final bool isTaxable;
  final bool isActive;
  final DateTime effectiveDate;
  final DateTime? expirationDate;
  final Map<String, dynamic>? eligibilityCriteria;
  final int priority;

  AllowanceRule({
    required this.id,
    required this.name,
    required this.description,
    required this.type,
    required this.calculationType,
    required this.value,
    this.minAmount,
    this.maxAmount,
    required this.isTaxable,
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
        'isTaxable': isTaxable,
        'isActive': isActive,
        'effectiveDate': effectiveDate.toIso8601String(),
        'expirationDate': expirationDate?.toIso8601String(),
        'eligibilityCriteria': eligibilityCriteria,
        'priority': priority,
      };

  factory AllowanceRule.fromJson(Map<String, dynamic> json) => AllowanceRule(
        id: json['id'],
        name: json['name'],
        description: json['description'],
        type: AllowanceType.values.firstWhere(
          (e) => e.name == json['type'],
          orElse: () => AllowanceType.other,
        ),
        calculationType: AllowanceCalculationType.values.firstWhere(
          (e) => e.name == json['calculationType'],
          orElse: () => AllowanceCalculationType.fixedAmount,
        ),
        value: (json['value'] as num).toDouble(),
        minAmount: json['minAmount'] != null ? (json['minAmount'] as num).toDouble() : null,
        maxAmount: json['maxAmount'] != null ? (json['maxAmount'] as num).toDouble() : null,
        isTaxable: json['isTaxable'],
        isActive: json['isActive'],
        effectiveDate: DateTime.parse(json['effectiveDate']),
        expirationDate: json['expirationDate'] != null ? DateTime.parse(json['expirationDate']) : null,
        eligibilityCriteria: json['eligibilityCriteria'] != null 
            ? Map<String, dynamic>.from(json['eligibilityCriteria'])
            : null,
        priority: json['priority'] ?? 0,
      );
}

class AllowanceService {
  final UnifiedDatabaseService _dbService = UnifiedDatabaseService();

  Future<void> initialize() async {
    try {
      await _dbService.ensureReady();
      
      // Create allowance rules table
      await _dbService.db.execute('''
        CREATE TABLE IF NOT EXISTS allowance_rules (
          id TEXT PRIMARY KEY,
          name TEXT NOT NULL,
          description TEXT,
          type TEXT NOT NULL,
          calculationType TEXT NOT NULL,
          value REAL NOT NULL,
          minAmount REAL,
          maxAmount REAL,
          isTaxable INTEGER NOT NULL,
          isActive INTEGER NOT NULL,
          effectiveDate TEXT NOT NULL,
          expirationDate TEXT,
          eligibilityCriteria TEXT,
          priority INTEGER DEFAULT 0,
          created_at TEXT DEFAULT CURRENT_TIMESTAMP,
          updated_at TEXT DEFAULT CURRENT_TIMESTAMP
        )
      ''');

      // Create employee allowances table
      await _dbService.db.execute('''
        CREATE TABLE IF NOT EXISTS employee_allowances (
          id TEXT PRIMARY KEY,
          employeeId TEXT NOT NULL,
          allowanceRuleId TEXT NOT NULL,
          amount REAL NOT NULL,
          isActive INTEGER NOT NULL,
          startDate TEXT NOT NULL,
          endDate TEXT,
          notes TEXT,
          created_at TEXT DEFAULT CURRENT_TIMESTAMP,
          updated_at TEXT DEFAULT CURRENT_TIMESTAMP,
          FOREIGN KEY (allowanceRuleId) REFERENCES allowance_rules (id),
          FOREIGN KEY (employeeId) REFERENCES employees (id)
        )
      ''');

      // Seed default allowance rules
      await _seedDefaultAllowanceRules();
    } catch (e) {
      Logger.error('Error initializing allowance service: $e');
    }
  }

  Future<void> _seedDefaultAllowanceRules() async {
    final existingRules = await _dbService.db.query('allowance_rules');
    if (existingRules.isEmpty) {
      final defaultRules = [
        {
          'id': 'housing_allowance',
          'name': 'Housing Allowance',
          'description': 'Monthly housing stipend',
          'type': AllowanceType.housing.name,
          'calculationType': AllowanceCalculationType.fixedAmount.name,
          'value': 1000.0,
          'isTaxable': true,
          'isActive': true,
          'effectiveDate': DateTime(2023, 1, 1).toIso8601String(),
          'priority': 1,
        },
        {
          'id': 'transportation_allowance',
          'name': 'Transportation Allowance',
          'description': 'Monthly transportation stipend',
          'type': AllowanceType.transportation.name,
          'calculationType': AllowanceCalculationType.fixedAmount.name,
          'value': 300.0,
          'isTaxable': true,
          'isActive': true,
          'effectiveDate': DateTime(2023, 1, 1).toIso8601String(),
          'priority': 2,
        },
        {
          'id': 'meal_allowance',
          'name': 'Meal Allowance',
          'description': 'Daily meal allowance',
          'type': AllowanceType.meal.name,
          'calculationType': AllowanceCalculationType.fixedAmount.name,
          'value': 25.0,
          'maxAmount': 550.0, // 22 working days
          'isTaxable': false,
          'isActive': true,
          'effectiveDate': DateTime(2023, 1, 1).toIso8601String(),
          'priority': 3,
        },
        {
          'id': 'communication_allowance',
          'name': 'Communication Allowance',
          'description': 'Monthly communication expenses',
          'type': AllowanceType.communication.name,
          'calculationType': AllowanceCalculationType.fixedAmount.name,
          'value': 100.0,
          'isTaxable': true,
          'isActive': true,
          'effectiveDate': DateTime(2023, 1, 1).toIso8601String(),
          'priority': 4,
        },
      ];

      for (var rule in defaultRules) {
        await _dbService.db.insert('allowance_rules', rule);
      }
    }
  }

  Future<String> addAllowanceRule(AllowanceRule rule) async {
    final result = await _dbService.db.insert('allowance_rules', rule.toJson());
    return result.toString();
  }

  Future<void> updateAllowanceRule(String id, Map<String, dynamic> updates) async {
    await _dbService.db.update(
      'allowance_rules',
      {...updates, 'updated_at': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteAllowanceRule(String id) async {
    await _dbService.db.delete(
      'allowance_rules',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<AllowanceRule>> getAllAllowanceRules({bool activeOnly = true}) async {
    final whereClause = activeOnly ? 'WHERE isActive = 1' : '';
    final rules = await _dbService.db.rawQuery('''
      SELECT * FROM allowance_rules 
      $whereClause 
      ORDER BY priority ASC, name ASC
    ''');

    return rules.map((rule) => AllowanceRule.fromJson(rule)).toList();
  }

  Future<AllowanceRule?> getAllowanceRule(String id) async {
    final rules = await _dbService.db.query(
      'allowance_rules',
      where: 'id = ?',
      whereArgs: [id],
    );

    if (rules.isNotEmpty) {
      return AllowanceRule.fromJson(rules.first);
    }
    return null;
  }

  Future<String> addEmployeeAllowance({
    required String employeeId,
    required String allowanceRuleId,
    required double amount,
    required DateTime startDate,
    DateTime? endDate,
    String? notes,
  }) async {
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    
    final result = await _dbService.db.insert('employee_allowances', {
      'id': id,
      'employeeId': employeeId,
      'allowanceRuleId': allowanceRuleId,
      'amount': amount,
      'isActive': true,
      'startDate': startDate.toIso8601String(),
      'endDate': endDate?.toIso8601String(),
      'notes': notes,
    });

    return result.toString();
  }

  Future<List<Map<String, dynamic>>> getEmployeeAllowances(String employeeId, {bool activeOnly = true}) async {
    final whereClause = activeOnly ? 'AND ea.isActive = 1' : '';
    final allowances = await _dbService.db.rawQuery('''
      SELECT 
        ea.*,
        ar.name as allowanceName,
        ar.type as allowanceType,
        ar.calculationType,
        ar.value as ruleValue,
        ar.isTaxable
      FROM employee_allowances ea
      JOIN allowance_rules ar ON ea.allowanceRuleId = ar.id
      WHERE ea.employeeId = ? $whereClause
      ORDER BY ar.priority ASC, ar.name ASC
    ''', [employeeId]);

    return allowances;
  }

  Future<void> updateEmployeeAllowance(String id, Map<String, dynamic> updates) async {
    await _dbService.db.update(
      'employee_allowances',
      {...updates, 'updated_at': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deactivateEmployeeAllowance(String id) async {
    await _dbService.db.update(
      'employee_allowances',
      {'isActive': false, 'endDate': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<Map<String, dynamic>> calculateAllowances({
    required String employeeId,
    required double basicSalary,
  }) async {
    final employeeAllowances = await getEmployeeAllowances(employeeId);
    final taxableAllowances = <String, double>{};
    final nonTaxableAllowances = <String, double>{};

    double totalTaxableAllowances = 0;
    double totalNonTaxableAllowances = 0;

    for (var allowance in employeeAllowances) {
      final rule = await getAllowanceRule(allowance['allowanceRuleId']);
      if (rule == null) continue;

      double amount = _calculateAllowanceAmount(
        rule: rule,
        configuredAmount: (allowance['amount'] as num).toDouble(),
        basicSalary: basicSalary,
      );

      if (rule.isTaxable) {
        taxableAllowances[rule.name] = amount;
        totalTaxableAllowances += amount;
      } else {
        nonTaxableAllowances[rule.name] = amount;
        totalNonTaxableAllowances += amount;
      }
    }

    return {
      'taxableAllowances': taxableAllowances,
      'nonTaxableAllowances': nonTaxableAllowances,
      'totalTaxableAllowances': totalTaxableAllowances,
      'totalNonTaxableAllowances': totalNonTaxableAllowances,
      'totalAllowances': totalTaxableAllowances + totalNonTaxableAllowances,
    };
  }

  double _calculateAllowanceAmount({
    required AllowanceRule rule,
    required double configuredAmount,
    required double basicSalary,
  }) {
    switch (rule.calculationType) {
      case AllowanceCalculationType.percentage:
        final amount = basicSalary * rule.value;
        return _applyLimits(amount, rule);
      case AllowanceCalculationType.fixedAmount:
        return _applyLimits(configuredAmount, rule);
      case AllowanceCalculationType.tiered:
        // Implement tiered calculation logic here
        return _applyLimits(configuredAmount, rule);
      case AllowanceCalculationType.custom:
        // Implement custom calculation logic here
        return _applyLimits(configuredAmount, rule);
    }
  }

  double _applyLimits(double amount, AllowanceRule rule) {
    if (rule.minAmount != null && amount < rule.minAmount!) {
      return rule.minAmount!;
    }
    if (rule.maxAmount != null && amount > rule.maxAmount!) {
      return rule.maxAmount!;
    }
    return amount;
  }

  Future<bool> isEmployeeEligible(String employeeId, AllowanceRule rule) async {
    if (rule.eligibilityCriteria == null) return true;

    // Implement eligibility checking based on criteria
    // This could check department, employment status, tenure, etc.
    // For now, return true as a placeholder
    return true;
  }

  Future<List<Map<String, dynamic>>> getAllowanceHistory(String employeeId, {int months = 12}) async {
    final cutoffDate = DateTime.now().subtract(Duration(days: 30 * months));
    
    final history = await _dbService.db.rawQuery('''
      SELECT 
        ea.*,
        ar.name as allowanceName,
        ar.type as allowanceType,
        ar.isTaxable
      FROM employee_allowances ea
      JOIN allowance_rules ar ON ea.allowanceRuleId = ar.id
      WHERE ea.employeeId = ? AND ea.startDate >= ?
      ORDER BY ea.startDate DESC
    ''', [employeeId, cutoffDate.toIso8601String()]);

    return history;
  }

  Future<double> getTotalAllowancesForPeriod(String employeeId, DateTime startDate, DateTime endDate) async {
    final allowances = await _dbService.db.rawQuery('''
      SELECT SUM(amount) as total
      FROM employee_allowances
      WHERE employeeId = ? 
        AND startDate <= ? 
        AND (endDate IS NULL OR endDate >= ?)
        AND isActive = 1
    ''', [employeeId, endDate.toIso8601String(), startDate.toIso8601String()]);

    final total = allowances.first['total'];
    if (total is int) {
      return total.toDouble();
    } else if (total is double) {
      return total;
    } else {
      return 0.0;
    }
  }
}
