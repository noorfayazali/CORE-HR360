
import 'package:hr360/services/unified_database_service.dart';
import 'package:hr360/models/calculation_engine_models.dart';
import 'package:hr360/models/compliance_models.dart';
import 'package:hr360/utils/logger.dart';
import 'package:uuid/uuid.dart';
import 'package:sqflite/sqflite.dart';

class SeedService {
  final UnifiedDatabaseService _dbService = UnifiedDatabaseService();

  Future<void> seedAll() async {
    await seedCalculationRules();
    await seedComplianceRules();
    await seedDefaultLeaveTypes();
    Logger.info('Seeding Completed.');
  }

  Future<void> seedCalculationRules() async {
    final db = await _dbService.database;
    
    // Check if rules exist
    final count = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM calculation_rules'));
    if ((count ?? 0) > 0) return;

    Logger.info('Seeding Calculation Rules...');

    final rules = [
      _createRule(
        name: 'Basic Salary', 
        ruleCode: 'BASIC',
        type: RuleType.payroll, 
        description: 'Fixed Basic Salary (40% of CTC/Salary)', 
        formula: 'salary * 0.40', // Simple percentage
        parameters: {'percent': 40}
      ),
      _createRule(
        name: 'HRA', 
        ruleCode: 'HRA',
        type: RuleType.payroll, 
        description: 'House Rent Allowance (50% of Basic)', 
        formula: 'BASIC * 0.50', 
        parameters: {'percent': 50},
        dependencyRules: ['BASIC']
      ),
      _createRule(
        name: 'DA', 
        ruleCode: 'DA',
        type: RuleType.payroll, 
        description: 'Dearness Allowance (10% of Basic)', 
        formula: 'BASIC * 0.10', 
        parameters: {'percent': 10},
        dependencyRules: ['BASIC']
      ),
      _createRule(
        name: 'Special Allowance', 
        ruleCode: 'SPL',
        type: RuleType.payroll, 
        description: 'Balancing Component', 
        formula: 'salary - BASIC - HRA - DA', 
        parameters: {},
        dependencyRules: ['BASIC', 'HRA', 'DA']
      ),
      _createRule(
        name: 'PF Deduction', 
        ruleCode: 'PF',
        type: RuleType.deduction, 
        description: 'Provident Fund (12% of Basic, Cap 1800)', 
        formula: 'MIN(BASIC * 0.12, 1800)', 
        parameters: {'percent': 12, 'cap': 1800},
        dependencyRules: ['BASIC']
      ),
      _createRule(
        name: 'Professional Tax',
        ruleCode: 'PT',
        type: RuleType.deduction,
        description: 'Standard PT',
        formula: 'gross_salary > 10000 ? 200 : 0',
        parameters: {},
         dependencyRules: ['GROSS']
      ),
      _createRule(
        name: 'Income Tax FY25', 
        ruleCode: 'TAX_FY25',
        type: RuleType.tax, 
        description: 'Standard Slab Tax (Simplified)', 
        // Formula supports annual projection
        formula: '(annual_income - 500000) * 0.10', 
        parameters: {}
      ),
      _createRule(
        name: 'Overtime Standard', 
        ruleCode: 'OT_STD',
        type: RuleType.overtime, 
        description: '1.5x Hourly Rate', 
        formula: '(salary / 22 / 8) * 1.5 * overtime_hours', // Avg 22 days, 8 hrs
        parameters: {'multiplier': 1.5}
      ),
    ];

    for (var rule in rules) {
      await db.insert('calculation_rules', rule.toMap());
    }
  }

  Future<void> seedComplianceRules() async {
    final db = await _dbService.database;
    final count = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM compliance_rules'));
    if ((count ?? 0) > 0) return;

    Logger.info('Seeding Compliance Rules...');

    final rules = [
      ComplianceRule(
        id: const Uuid().v4(),
        region: 'IN',
        category: ComplianceCategory.labor,
        name: 'Max Work Hours',
        description: 'Maximum 48 hours per week',
        config: {'max_weekly_hours': 48},
        isBlocking: false,
        alertMessage: 'Employee has exceeded 48 hours/week.',
      ),
      ComplianceRule(
        id: const Uuid().v4(),
        region: 'IN',
        category: ComplianceCategory.internal,
        name: 'Min Leave Notice',
        description: 'Leave > 3 days requires 7 days notice',
        config: {'min_notice_days': 7, 'leave_threshold_days': 3},
        isBlocking: true,
        alertMessage: 'Leaves > 3 days require 7 days advance notice.',
      ),
    ];

    for (var rule in rules) {
      await db.insert('compliance_rules', rule.toMap());
    }
  }

  Future<void> seedDefaultLeaveTypes() async {
    final db = await _dbService.database;
    // Check if table exists
    final tables = await db.rawQuery("SELECT name FROM sqlite_master WHERE type='table' AND name='leave_types'");
    if (tables.isEmpty) return;

    final count = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM leave_types'));
    if ((count ?? 0) > 0) return;
    
    Logger.info('Seeding Leave Types...');

    final types = [
        {'id': const Uuid().v4(), 'name': 'Casual Leave', 'annualQuota': 12, 'isPaid': 1},
        {'id': const Uuid().v4(), 'name': 'Sick Leave', 'annualQuota': 10, 'isPaid': 1},
        {'id': const Uuid().v4(), 'name': 'Earned Leave', 'annualQuota': 15, 'isPaid': 1, 'carryForwardLimit': 45},
        {'id': const Uuid().v4(), 'name': 'Loss of Pay', 'annualQuota': 0, 'isPaid': 0},
        {'id': const Uuid().v4(), 'name': 'Maternity Leave', 'annualQuota': 180, 'isPaid': 1},
        {'id': const Uuid().v4(), 'name': 'Paternity Leave', 'annualQuota': 15, 'isPaid': 1},
    ];

    for (var type in types) {
       type['createdAt'] = DateTime.now().toIso8601String();
       type['updatedAt'] = DateTime.now().toIso8601String();
       await db.insert('leave_types', type);
    }
  }

  CalculationRule _createRule({
    required String name,
    required String ruleCode,
    required RuleType type,
    required String description,
    required String formula,
    required Map<String, dynamic> parameters,
    List<String>? dependencyRules,
  }) {
    return CalculationRule(
      id: const Uuid().v4(),
      name: name,
      ruleCode: ruleCode,
      type: type,
      description: description,
      formula: formula,
      parameters: parameters,
      version: 1,
      isActive: true,
      dependencyRules: dependencyRules,
      effectiveFrom: DateTime.now().subtract(const Duration(days: 365)),
      createdAt: DateTime.now(),
    );
  }
}
