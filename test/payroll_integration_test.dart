import 'package:flutter_test/flutter_test.dart';
import 'package:hr360/services/tax_calculation_service.dart';
import 'package:hr360/services/deduction_service.dart';
import 'package:hr360/services/allowance_service.dart';
import 'package:hr360/services/enhanced_payroll_service.dart';
import 'package:hr360/services/unified_database_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  // Initialize sqflite for testing
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('Payroll Integration Tests', () {
    late TaxCalculationService taxService;
    late DeductionService deductionService;
    late AllowanceService allowanceService;
    late EnhancedPayrollService payrollService;
    late UnifiedDatabaseService dbService;

    setUp(() async {
      dbService = UnifiedDatabaseService();
      taxService = TaxCalculationService();
      deductionService = DeductionService();
      allowanceService = AllowanceService();
      payrollService = EnhancedPayrollService();

      // Initialize database and services
      await dbService.ensureReady();
      await taxService.initialize();
      await deductionService.initialize();
      await allowanceService.initialize();
      await payrollService.initialize();
    });

    tearDown(() async {
      // Don't close database after each test to prevent "database_closed" errors
      // Database will be closed in tearDownAll
    });

    tearDownAll(() async {
      await dbService.close();
    });

    test('Tax Calculation Service - Basic Tax Calculation', () async {
      final taxes = await taxService.calculateAllTaxes(50000.0, 2);
      
      expect(taxes['federalTax'], greaterThan(0));
      expect(taxes['socialSecurityTax'], greaterThan(0));
      expect(taxes['medicareTax'], greaterThan(0));
      expect(taxes['totalTax'], greaterThan(0));
    });

    test('Deduction Service - Basic Deduction Setup', () async {
      // Add a test deduction
      final rule = DeductionRule(
        id: 'test_health_insurance',
        name: 'Health Insurance',
        description: 'Monthly health insurance premium',
        type: DeductionType.preTax,
        calculationType: DeductionCalculationType.fixedAmount,
        value: 200.0,
        isActive: true,
        effectiveDate: DateTime(2023, 1, 1),
      );

      await deductionService.addDeductionRule(rule);

      final rules = await deductionService.getAllDeductionRules();
      expect(rules, isNotEmpty);
    });

    test('Allowance Service - Basic Allowance Setup', () async {
      final rules = await allowanceService.getAllAllowanceRules();
      expect(rules, isNotEmpty); // Should have default allowances
    });

    test('Payroll Service - Complete Payroll Calculation', () async {
      const employeeId = 'test_employee_001';
      const basicSalary = 5000.0;
      
      // Add employee allowances
      await allowanceService.addEmployeeAllowance(
        employeeId: employeeId,
        allowanceRuleId: 'housing_allowance',
        amount: 1000.0,
        startDate: DateTime(2023, 1, 1),
      );

      await allowanceService.addEmployeeAllowance(
        employeeId: employeeId,
        allowanceRuleId: 'transportation_allowance',
        amount: 300.0,
        startDate: DateTime(2023, 1, 1),
      );

      // Add employee deductions
      await deductionService.addEmployeeDeduction(
        employeeId: employeeId,
        deductionRuleId: (await deductionService.getAllDeductionRules()).first.id,
        amount: 200.0,
        startDate: DateTime(2023, 1, 1),
      );

      // Calculate payroll
      final period = PayrollPeriod(
        startDate: DateTime(2023, 1, 1),
        endDate: DateTime(2023, 1, 31),
        frequency: PayrollFrequency.monthly,
      );

      final calculation = await payrollService.calculatePayroll(
        employeeId: employeeId,
        basicSalary: basicSalary,
        period: period,
        allowances: 2,
      );

      // Verify calculation structure
      expect(calculation['basicSalary'], basicSalary);
      expect(calculation['grossPay'], greaterThan(basicSalary));
      expect(calculation['netPay'], lessThan(calculation['grossPay']));
      expect(calculation['taxes'], isA<Map<String, double>>());
      expect(calculation['deductions'], isA<Map<String, dynamic>>());
      expect(calculation['allowances'], isA<Map<String, dynamic>>());
    });

    test('Payroll Service - Process Payroll Record', () async {
      const employeeId = 'test_employee_002';
      const basicSalary = 6000.0;

      final period = PayrollPeriod(
        startDate: DateTime(2023, 2, 1),
        endDate: DateTime(2023, 2, 28),
        frequency: PayrollFrequency.monthly,
      );

      final payrollId = await payrollService.processPayroll(
        employeeId: employeeId,
        basicSalary: basicSalary,
        period: period,
        allowances: 1,
        notes: 'Test payroll processing',
      );

      expect(payrollId, isNotEmpty);

      // Verify record was saved
      final record = await payrollService.getPayrollRecord(payrollId);
      expect(record, isNotNull);
      expect(record!.employeeId, employeeId);
      expect(record.basicSalary, basicSalary);
      expect(record.status, PayrollStatus.completed);
    });

    test('Payroll Service - Overtime Calculation', () async {
      final overtimePay = await payrollService.calculateOvertimePay(
        hourlyRate: 25.0,
        overtimeHours: 10.0,
        isDoubleOvertime: false,
      );

      // Regular overtime: 25 * 1.5 * 10 = 375
      expect(overtimePay, 375.0);

      final doubleOvertimePay = await payrollService.calculateOvertimePay(
        hourlyRate: 25.0,
        overtimeHours: 10.0,
        isDoubleOvertime: true,
      );

      // Double overtime: 25 * 2.0 * 10 = 500
      expect(doubleOvertimePay, 500.0);
    });

    test('Payroll Service - Payroll Summary', () async {
      final summary = await payrollService.getPayrollSummary(
        DateTime(2023, 1, 1),
        DateTime(2023, 12, 31),
      );

      expect(summary['totalRecords'], isNotNull);
      expect(summary['totalGrossPay'], isNotNull);
      expect(summary['totalNetPay'], isNotNull);
      expect(summary['totalTaxes'], isNotNull);
      expect(summary['averageNetPay'], isNotNull);
    });

    test('Payroll Service - Settings Management', () async {
      await payrollService.updatePayrollSetting(
        'test_setting',
        'test_value',
        description: 'Test setting for payroll',
      );

      final settings = await payrollService.getAllPayrollSettings();
      expect(settings['test_setting'], 'test_value');
    });
  });

  group('Edge Case Tests', () {
    late EnhancedPayrollService payrollService;

    setUp(() async {
      payrollService = EnhancedPayrollService();
      await payrollService.initialize();
    });

    test('Zero Income Tax Calculation', () async {
      final taxes = await TaxCalculationService().calculateAllTaxes(0.0, 1);
      expect(taxes['federalTax'], 0.0);
      expect(taxes['socialSecurityTax'], 0.0);
      expect(taxes['medicareTax'], 0.0);
      expect(taxes['totalTax'], 0.0);
    });

    test('High Income Tax Calculation', () async {
      final taxes = await TaxCalculationService().calculateAllTaxes(250000.0, 1);
      expect(taxes['federalTax'], greaterThan(0));
      expect(taxes['socialSecurityTax'], greaterThan(0));
      expect(taxes['medicareTax'], greaterThan(0));
      expect(taxes['totalTax'], greaterThan(0));
    });

    test('Negative Income Handling', () async {
      // Should handle negative values gracefully
      final taxes = await TaxCalculationService().calculateAllTaxes(-1000.0, 1);
      expect(taxes['federalTax'], 0.0);
      expect(taxes['socialSecurityTax'], 0.0);
      expect(taxes['medicareTax'], 0.0);
      expect(taxes['totalTax'], 0.0);
    });
  });

  group('Performance Tests', () {
    late EnhancedPayrollService payrollService;

    setUp(() async {
      payrollService = EnhancedPayrollService();
      await payrollService.initialize();
    });

    test('Multiple Payroll Calculations Performance', () async {
      const testCount = 10;
      final durations = <Duration>[];

      for (var i = 0; i < testCount; i++) {
        final startTime = DateTime.now();
        
        await payrollService.calculatePayroll(
          employeeId: 'perf_test_$i',
          basicSalary: 5000.0 + (i * 1000.0),
          period: PayrollPeriod(
            startDate: DateTime(2023, 1, 1),
            endDate: DateTime(2023, 1, 31),
            frequency: PayrollFrequency.monthly,
          ),
          allowances: 2,
        );

        final endTime = DateTime.now();
        durations.add(endTime.difference(startTime));
      }

      // Average should be reasonable (less than 1 second per calculation)
      final averageDuration = durations.fold(
        Duration.zero,
        (prev, element) => prev + element,
      ) ~/ testCount;

      expect(averageDuration.inMilliseconds, lessThan(1000));
    });
  });
}
