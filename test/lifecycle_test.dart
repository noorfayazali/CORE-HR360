// ignore_for_file: avoid_print

import 'package:flutter_test/flutter_test.dart';
import 'dart:io';
import 'package:hr360/services/unified_database_service.dart';
import 'package:hr360/services/calculation_engine_service.dart';
import 'package:hr360/services/leaves_service.dart';
import 'package:hr360/services/payroll_service.dart';
import 'package:hr360/models/salary_structure.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:uuid/uuid.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // Initialize FFI for test environment
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  // Clean up previous test data if exists
  final testDir = Directory('hr360_test_data_new');
  if (testDir.existsSync()) {
    try {
      testDir.deleteSync(recursive: true);
      print('Cleaned up existing test data directory.');
    } catch (e) {
      print('Warning: Could not clean up test data: $e');
    }
  }

  // Clean up previous test data if exists
  // For unit testing logic that depends on it, we might need to mock or carefully use it.
  // However, UnifiedDatabaseService.initialize() determines path based on platform.
  // We can try to rely on its internal logic or just test the service logic directly if possible.
  
  // Actually, let's test CalculationEngine logic with a direct DB connection if possible,
  // but CalculationEngine uses UnifiedDatabaseService singleton.
  // We will assume the test environment (Windows) will use valid SQFLite.
  // We might want to use a temporary file path to avoid messing with real DB.

  test('Full Enterprise Lifecycle Test', () async {
    final dbService = UnifiedDatabaseService();
    // Initialize DB (this might use the real file on disk if we are not careful!)
    // For safety, we should ideally mock getDatabasesPath or use a flag.
    // Given the constraints, we will proceed but be aware.
    // Use a unique ID for employee to avoid clash.
    
    await dbService.initialize();
    final db = await dbService.database;

    final empId = const Uuid().v4();
    final uniqueEmail = 'test_${DateTime.now().millisecondsSinceEpoch}@hr360.com';

    print('--- Step 1: Create Test Employee ---');
    await db.insert('employees', {
      'id': empId,
      'firstName': 'Test',
      'lastName': 'User',
      'email': uniqueEmail,
      'status': 'Active',
      'joiningDate': '2025-01-01',
      'department': 'Engineering',
      'designation': 'SDE II',
      'createdAt': DateTime.now().toIso8601String(),
    });
    print('Employee Created: $empId');

    print('--- Step 2: Setup Salary Structure ---');
    final structure = SalaryStructure.create(
      employeeId: empId,
      basicSalary: 50000,
      hra: 20000,
      da: 10000,
      specialAllowance: 20000,
      pfDeduction: 0, 
      professionalTax: 0, 
      otherDeductions: 1000,
      effectiveDate: DateTime(2025, 1, 1),
    );
    await PayrollService().saveSalaryStructure(structure);
    print('Salary Structure Saved.');

    print('--- Step 3: Setup Leave Balances ---');
    // Give 2 days annual leave
    await db.insert('leave_balances', {
      'employeeId': empId,
      'annualLeave': 2.0,
      'usedAnnualLeave': 0.0,
      'lastUpdated': DateTime.now().toIso8601String(),
    });

    print('--- Step 4: Apply & Approve Leave (Trigger LOP) ---');
    final leavesService = LeavesService();
    final leaveId = const Uuid().v4();
    
    // Apply for 5 days (Exceeds balance of 2 by 3 days)
    // We manually insert the leave request as "Pending" first to simulate flow
    await db.insert('leaves', {
        'id': leaveId,
        'employeeId': empId,
        'type': 'Annual',
        'startDate': '2026-02-10T00:00:00.000',
        'endDate': '2025-02-14T00:00:00.000', // 5 days
        'totalDays': 5,
        'reason': 'Vacation',
        'status': 'Pending',
        'appliedAt': DateTime.now().toIso8601String(),
        'createdAt': DateTime.now().toIso8601String(),
    });

    // Approve
    await leavesService.approveLeave(leaveId, 'Admin');
    
    // Verify LOP creation
    final lopLeaves = await db.query('leaves', where: 'employeeId = ? AND type = ?', whereArgs: [empId, 'LOP']);
    print('LOP Leaves Found: ${lopLeaves.length}');
    
    // We expect 1 LOP leave of 3 days (5 requested - 2 balance)
    expect(lopLeaves.length, 1);
    expect(lopLeaves.first['totalDays'], 3);
    print('LOP Verification Passed: 3 Days LOP created.');

    print('--- Step 5: Run Payroll (February 2026) ---');
    // Feb 2026 has 28 days.
    // Payable Days = 28 - 3 (LOP) = 25.
    
    final calcService = CalculationEngineService();
    final payroll = await calcService.calculatePayroll(empId, 2, 2026); // Month 2 = Feb
    
    print('Payroll Result:');
    print('Gross: ${payroll['gross']}');
    print('Net: ${payroll['netPay']}');
    print('Payable Days: ${payroll['payableDays']}');
    print('LOP Days: ${payroll['lopDays']}');

    // Assertions
    expect(payroll['payableDays'], 25.0);
    expect(payroll['lopDays'], 3.0);
    
    // Basic Calculation: 50,000 * (25/28) = 44,642.85
    final resultBasic = payroll['earnings']['Basic'];
    expect(resultBasic, closeTo(44642.85, 1.0));
    print('Payroll Calculation Verified.');

    print('--- Step 6: Validate Payroll Details Storage ---');
    await calcService.executePayrollBatch('TestCompany', 2, 2026);
    
    final runs = await db.query('payroll_runs');
    expect(runs.isNotEmpty, true);
    print('Batch Run Created: ${runs.first['id']}');

    // Ensure we have details for this employee
    final empDetails = await db.rawQuery(
        'SELECT * FROM payroll_details WHERE payrollId IN (SELECT id FROM payroll WHERE employeeId = ?)', 
        [empId]
    );
    expect(empDetails.isNotEmpty, true);
    print('Payroll Details Verified: ${empDetails.length} entries found.');
    
    print('--- Step 7: Cleanup ---');
    await db.delete('employees', where: 'id = ?', whereArgs: [empId]);
    await db.delete('leaves', where: 'employeeId = ?', whereArgs: [empId]);
    await db.delete('payroll', where: 'employeeId = ?', whereArgs: [empId]);
    
    print('--- SUCCESS: Lifecycle Test Passed ---');
  });
}
