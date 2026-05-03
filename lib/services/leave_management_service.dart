import 'package:hr360/models/leave.dart' as hr360_leave;
import 'package:hr360/services/unified_database_service.dart';
import 'package:hr360/models/leave_config.dart';
import 'package:hr360/models/leave_ledger.dart';
import 'package:hr360/services/payroll_service.dart';
import 'package:hr360/utils/logger.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:uuid/uuid.dart';

class LeaveManagementService {
  final UnifiedDatabaseService _dbService = UnifiedDatabaseService();
  final PayrollService _payrollService = PayrollService();
  final Uuid _uuid = const Uuid();

  Future<void> initialize() async {
    Logger.info('LeaveManagementService: initialized');
  }

  List<LeaveType> getCorporateLeaveTypes({String? organizationId}) {
    return [
      LeaveType(id: 'EL', organizationId: organizationId, name: 'Paid Leave', description: 'Annual Paid leave', annualQuota: 20, carryForwardLimit: 30, isPaid: true, isConfigurable: false, requiresApproval: true, genderApplicability: 'All', createdAt: DateTime.now(), updatedAt: DateTime.now()),
      LeaveType(id: 'CL', organizationId: organizationId, name: 'Casual Leave', description: 'Urgent personal matters', annualQuota: 8, carryForwardLimit: 0, isPaid: true, isConfigurable: false, requiresApproval: true, genderApplicability: 'All', createdAt: DateTime.now(), updatedAt: DateTime.now()),
      LeaveType(id: 'SL', organizationId: organizationId, name: 'Sick Leave', description: 'Medical reasons', annualQuota: 10, carryForwardLimit: 0, isPaid: true, isConfigurable: false, requiresApproval: true, genderApplicability: 'All', createdAt: DateTime.now(), updatedAt: DateTime.now()),
      LeaveType(id: 'ML', organizationId: organizationId, name: 'Maternity Leave', description: 'For expecting mothers', annualQuota: 182, carryForwardLimit: 0, isPaid: true, isConfigurable: false, requiresApproval: true, genderApplicability: 'Female', createdAt: DateTime.now(), updatedAt: DateTime.now()),
      LeaveType(id: 'PL', organizationId: organizationId, name: 'Paternity Leave', description: 'For expecting fathers', annualQuota: 15, carryForwardLimit: 0, isPaid: true, isConfigurable: false, requiresApproval: true, genderApplicability: 'Male', createdAt: DateTime.now(), updatedAt: DateTime.now()),
      LeaveType(id: 'CO', organizationId: organizationId, name: 'Comp-Off', description: 'Compensatory leave', annualQuota: 0, carryForwardLimit: 0, isPaid: true, isConfigurable: false, requiresApproval: true, genderApplicability: 'All', createdAt: DateTime.now(), updatedAt: DateTime.now()),
      LeaveType(id: 'BL', organizationId: organizationId, name: 'Bereavement Leave', description: '3-5 days per event', annualQuota: 5, carryForwardLimit: 0, isPaid: true, isConfigurable: false, requiresApproval: true, genderApplicability: 'All', createdAt: DateTime.now(), updatedAt: DateTime.now()),
      LeaveType(id: 'ML2', organizationId: organizationId, name: 'Marriage Leave', description: 'Once per employment', annualQuota: 5, carryForwardLimit: 0, isPaid: true, isConfigurable: false, requiresApproval: true, genderApplicability: 'All', createdAt: DateTime.now(), updatedAt: DateTime.now()),
      LeaveType(id: 'STDL', organizationId: organizationId, name: 'Study Leave', description: 'Academic studies', annualQuota: 10, carryForwardLimit: 0, isPaid: false, isConfigurable: false, requiresApproval: true, genderApplicability: 'All', createdAt: DateTime.now(), updatedAt: DateTime.now()),
      LeaveType(id: 'SABL', organizationId: organizationId, name: 'Sabbatical Leave', description: 'Eligible after 3-5 years', annualQuota: 180, carryForwardLimit: 0, isPaid: false, isConfigurable: false, requiresApproval: true, genderApplicability: 'All', eligibilityCondition: 'years_of_service >= 3', createdAt: DateTime.now(), updatedAt: DateTime.now()),
      LeaveType(id: 'LWP', organizationId: organizationId, name: 'Unpaid Leave', description: 'Loss of Pay', annualQuota: 0, carryForwardLimit: 0, isPaid: false, isConfigurable: false, requiresApproval: true, genderApplicability: 'All', createdAt: DateTime.now(), updatedAt: DateTime.now()),
      LeaveType(id: 'BTHL', organizationId: organizationId, name: 'Birthday Leave', description: '1 day per year', annualQuota: 1, carryForwardLimit: 0, isPaid: true, isConfigurable: false, requiresApproval: false, genderApplicability: 'All', createdAt: DateTime.now(), updatedAt: DateTime.now()),
      LeaveType(id: 'ADPL', organizationId: organizationId, name: 'Adoption Leave', description: 'For adoptive parents', annualQuota: 90, carryForwardLimit: 0, isPaid: true, isConfigurable: false, requiresApproval: true, genderApplicability: 'All', createdAt: DateTime.now(), updatedAt: DateTime.now()),
      LeaveType(id: 'VOTL', organizationId: organizationId, name: 'Voting Leave', description: '1 day per election cycle', annualQuota: 1, carryForwardLimit: 0, isPaid: true, isConfigurable: false, requiresApproval: false, genderApplicability: 'All', createdAt: DateTime.now(), updatedAt: DateTime.now()),
      LeaveType(id: 'EML', organizationId: organizationId, name: 'Emergency Leave', description: 'Emergency situations', annualQuota: 3, carryForwardLimit: 0, isPaid: true, isConfigurable: false, requiresApproval: true, genderApplicability: 'All', createdAt: DateTime.now(), updatedAt: DateTime.now()),
    ];
  }

  Future<List<LeaveType>> fetchCorporateLeaveTypes({String? organizationId}) async {
    try {
      if (kIsWeb) return getCorporateLeaveTypes(organizationId: organizationId);
      final db = await _dbService.database;
      List<Map<String, Object?>> results;
      
      if (organizationId != null && organizationId.isNotEmpty) {
        results = await db.query('leave_types', where: 'organizationId = ? OR organizationId IS NULL', whereArgs: [organizationId]);
      } else {
        results = await db.query('leave_types');
      }

      if (results.isEmpty) {
        // Seed initial data
        final defaultTypes = getCorporateLeaveTypes(organizationId: organizationId);
        for (var type in defaultTypes) {
          final json = type.toJson();
          // Ensure organization_id is populated identically for consistent access in SQLite limits
          if (organizationId != null) {
            json['organization_id'] = organizationId;
          }
          await db.insert('leave_types', json);
        }
        return defaultTypes;
      }
      return results.map((r) => LeaveType.fromJson(r)).toList();
    } catch (e) {
      Logger.error('Failed to fetch corporate leave types from DB', e);
      return getCorporateLeaveTypes(organizationId: organizationId);
    }
  }

  Future<void> updateLeaveType(LeaveType leaveType) async {
    if (kIsWeb) return;
    try {
      final db = await _dbService.database;
      await db.update('leave_types', leaveType.toJson(), where: 'id = ?', whereArgs: [leaveType.id]);
    } catch (e) {
      Logger.error('Failed to update leave type', e);
    }
  }

  Future<void> addLeaveType(LeaveType leaveType) async {
    if (kIsWeb) return;
    try {
      final db = await _dbService.database;
      await db.insert('leave_types', leaveType.toJson());
    } catch (e) {
      Logger.error('Failed to add leave type', e);
    }
  }

  Future<void> deleteLeaveType(String leaveTypeId) async {
    if (kIsWeb) return;
    try {
      final db = await _dbService.database;
      await db.delete('leave_types', where: 'id = ?', whereArgs: [leaveTypeId]);
    } catch (e) {
      Logger.error('Failed to delete leave type', e);
    }
  }

  Future<void> logLedgerEntry(LeaveLedgerEntry entry) async {
    if (kIsWeb) return;
    try {
      final db = await _dbService.database;
      await db.insert('leave_ledger', entry.toJson());
      Logger.info('Logged leave ledger entry: ${entry.transactionType} for ${entry.days} days');
    } catch (e) {
      Logger.error('Failed to log leave ledger entry', e);
    }
  }

  Future<double> getAvailableBalance(String employeeId, String leaveType) async {
    if (kIsWeb) return 0.0;
    try {
      final db = await _dbService.database;
      final results = await db.query(
        'leave_ledger',
        where: 'employeeId = ? AND leaveType = ?',
        whereArgs: [employeeId, leaveType],
        orderBy: 'timestamp DESC',
        limit: 1,
      );
      if (results.isNotEmpty) {
        return (results.first['balanceAfter'] as num).toDouble();
      }
    } catch (e) {
      Logger.error('Error fetching balance from ledger, defaulting to 0', e);
    }
    return 0.0;
  }

  Future<void> _updateBalanceCache(String employeeId, String leaveType, double newBalance, {String? organizationId}) async {
    if (kIsWeb) return;
    try {
      final db = await _dbService.database;
      if (organizationId == null) {
        final empRes = await db.query('employees', columns: ['organization_id', 'organizationId'], where: 'id = ?', whereArgs: [employeeId]);
        if (empRes.isNotEmpty) {
           organizationId = empRes.first['organization_id']?.toString() ?? empRes.first['organizationId']?.toString();
        }
      }
      final results = await db.query('leave_balances', where: 'employeeId = ? AND leaveType = ?', whereArgs: [employeeId, leaveType]);
      if (results.isEmpty) {
        await db.insert('leave_balances', {
          'id': _uuid.v4(),
          'employeeId': employeeId,
          'organizationId': organizationId,
          'organization_id': organizationId,
          'leaveType': leaveType,
          'totalAllocated': 0.0, // Should be fetched from policy normally
          'used': 0.0,
          'remaining': newBalance,
          'lastUpdated': DateTime.now().toIso8601String()
        });
      } else {
        await db.update('leave_balances', {
            'remaining': newBalance,
            'lastUpdated': DateTime.now().toIso8601String()
        }, where: 'employeeId = ? AND leaveType = ?', whereArgs: [employeeId, leaveType]);
      }
    } catch (e) {
      Logger.error('Error updating balance cache', e);
    }
  }

  Future<void> accrueMonthlyLeaves() async {
    Logger.info('Running monthly leave accrual scheduler');
    if (kIsWeb) return;
    try {
      final db = await _dbService.database;
      final employees = await db.query('employees', where: 'status = ?', whereArgs: ['Active']);
      
      for (var emp in employees) {
        String empId = emp['id'].toString();
        String organizationId = emp['organization_id']?.toString() ?? emp['organizationId']?.toString() ?? '';
        
        // Fetch all leave types for this tenant that have annualQuota > 0.
        // For simplicity, we accrue 'EL'. Can be expanded dynamically.
        double currentEl = await getAvailableBalance(empId, 'EL');
        
        // Dynamic accrual logic based on leave policies
        final policies = await fetchCorporateLeaveTypes(organizationId: organizationId);
        final elPolicy = policies.firstWhere((p) => p.id == 'EL', orElse: () => getCorporateLeaveTypes().first);
        
        double accruedEl = elPolicy.annualQuota / 12; // e.g. 20 / 12 = 1.67
        
        double newBalance = currentEl + accruedEl;
        if (newBalance > elPolicy.carryForwardLimit) newBalance = elPolicy.carryForwardLimit.toDouble(); 
        
        final entry = LeaveLedgerEntry(
          id: _uuid.v4(),
          employeeId: empId,
          leaveType: 'EL',
          transactionType: 'ACCRUAL',
          days: accruedEl,
          balanceAfter: newBalance,
          policyVersion: '1.0',
          timestamp: DateTime.now(),
        );
        await logLedgerEntry(entry);
        await _updateBalanceCache(empId, 'EL', newBalance, organizationId: organizationId);
      }
    } catch (e) {
      Logger.error('Monthly accrual error', e);
    }
  }

  Future<bool> applyForLeave({
    required String employeeId,
    required String leaveType,
    required DateTime startDate,
    required DateTime endDate,
    required String reason,
    String? gender,
    int? maxConsecutiveDays,
  }) async {
    int requestedDays = endDate.difference(startDate).inDays + 1;
    final corporateTypes = await fetchCorporateLeaveTypes();
    final typeDef = corporateTypes.firstWhere((t) => t.id == leaveType, orElse: () => corporateTypes.first);

    if (typeDef.annualQuota > 0 && requestedDays > typeDef.annualQuota) {
      Logger.warning('Leave validation failed: requested days ($requestedDays) exceeds maximum allowed days (${typeDef.annualQuota}).');
      return false;
    }
    
    if (typeDef.genderApplicability != 'All' && typeDef.genderApplicability.toLowerCase() != gender?.toLowerCase()) {
      Logger.warning('Leave validation failed: Gender mismatch. ${typeDef.genderApplicability} vs $gender');
      return false;
    }
    
    if (maxConsecutiveDays != null && requestedDays > maxConsecutiveDays) {
      Logger.warning('Leave validation failed: Exceeds max consecutive days.');
      return false;
    }
    if (typeDef.eligibilityCondition != null && typeDef.eligibilityCondition!.contains('years_of_service >= 3')) {
      if (kIsWeb) return true; // stub for pure web
      final db = await _dbService.database;
      final empResult = await db.query('employees', where: 'id = ?', whereArgs: [employeeId]);
      if (empResult.isNotEmpty) {
        final joinDateStr = empResult.first['joiningDate'] as String?;
        if (joinDateStr != null && joinDateStr.isNotEmpty) {
          try {
            final joinDate = DateTime.parse(joinDateStr);
            final yearsOfService = DateTime.now().difference(joinDate).inDays / 365;
            if (yearsOfService < 3) {
              Logger.warning('Leave validation failed: Sabbatical requires 3+ years of service.');
              return false;
            }
          } catch(e) {
            // Default allow if unparseable
          }
        }
      }
    }
    
    double availableBalance = await getAvailableBalance(employeeId, leaveType);
    
    // ignore: unused_local_variable
    double approvedDays = requestedDays.toDouble();
    double lopDays = 0.0;
    
    if (requestedDays > availableBalance && typeDef.id != 'LWP' && typeDef.id != 'ML' && typeDef.id != 'PL') {
      lopDays = requestedDays - availableBalance;
      approvedDays = availableBalance;
    }

    // Process Leave Request Insertion
    final leaveRequest = hr360_leave.Leave(
      id: _uuid.v4(),
      employeeId: employeeId,
      type: leaveType,
      startDate: startDate,
      endDate: endDate,
      totalDays: requestedDays,
      reason: reason,
      status: hr360_leave.LeaveStatus.pending,
      appliedAt: DateTime.now(),
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
    
    try {
      if (kIsWeb) return true;
      final db = await _dbService.database;
      await db.insert('leaves', leaveRequest.toJson());
      
      // Auto-approve LWP if applicable (system generated)
      if (lopDays > 0) {
        final lwpRequest = hr360_leave.Leave(
          id: _uuid.v4(),
          employeeId: employeeId,
          type: 'LWP',
          startDate: startDate, 
          endDate: endDate,
          totalDays: lopDays.toInt(),
          reason: 'System Generated LWP due to insufficient $leaveType balance',
          status: hr360_leave.LeaveStatus.approved,
          appliedAt: DateTime.now(),
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );
         await db.insert('leaves', lwpRequest.toJson());
         
         final lwpEntry = LeaveLedgerEntry(
            id: _uuid.v4(),
            employeeId: employeeId,
            leaveType: 'LWP',
            transactionType: 'DEBIT',
            days: lopDays,
            balanceAfter: 0,
            policyVersion: '1.0',
            timestamp: DateTime.now(),
            approvedBy: 'SYSTEM',
         );
         await logLedgerEntry(lwpEntry);
         
         _triggerPayrollLWPDeduction(employeeId, lopDays);
      }
      return true;
    } catch (e) {
      Logger.error('Apply leave failed', e);
      return false;
    }
  }

  void _triggerPayrollLWPDeduction(String employeeId, double lopDays) {
    Logger.info('Triggering PayrollService to handle LWP calculation for $lopDays days.');
    _payrollService.runCorporatePayroll(
      employeeId: employeeId,
      month: DateTime.now().month,
      year: DateTime.now().year,
      lopDays: lopDays,
    );
  }

  Future<void> finalizeLeaveApproval(String leaveId, String approverId) async {
    if (kIsWeb) return;
    try {
      final db = await _dbService.database;
      final results = await db.query('leaves', where: 'id = ?', whereArgs: [leaveId]);
      if (results.isEmpty) return;
      
      final leaveData = results.first;
      String empId = leaveData['employeeId'] as String;
      String typeStr = leaveData['type'] as String;
      int days = leaveData['totalDays'] as int;
      String mappedType = _mapLeaveTypeToString(typeStr);
      
      await db.update('leaves', {
        'status': hr360_leave.LeaveStatus.approved.name,
        'approvedBy': approverId,
        'approvedAt': DateTime.now().toIso8601String(),
        'updatedAt': DateTime.now().toIso8601String(),
      }, where: 'id = ?', whereArgs: [leaveId]);

      if (mappedType != 'LWP') {
        double bal = await getAvailableBalance(empId, mappedType);
        double newBal = bal - days;
        if (newBal < 0) newBal = 0; 
        
        final entry = LeaveLedgerEntry(
          id: _uuid.v4(),
          employeeId: empId,
          leaveType: mappedType,
          transactionType: 'DEBIT',
          days: days.toDouble(),
          balanceAfter: newBal,
          policyVersion: '1.0',
          timestamp: DateTime.now(),
          approvedBy: approverId,
        );
        await logLedgerEntry(entry);
        await _updateBalanceCache(empId, mappedType, newBal);
      }
    } catch (e) {
      Logger.error('Finalize leave approval failed', e);
    }
  }

  Future<void> processCompOff(String employeeId, DateTime workDate) async {
    if (kIsWeb) return;
    double bal = await getAvailableBalance(employeeId, 'CO');
    double newBal = bal + 1.0;
    
    final entry = LeaveLedgerEntry(
        id: _uuid.v4(),
        employeeId: employeeId,
        leaveType: 'CO',
        transactionType: 'CREDIT',
        days: 1.0,
        balanceAfter: newBal,
        policyVersion: '1.0',
        timestamp: DateTime.now(),
    );
    await logLedgerEntry(entry);
    await _updateBalanceCache(employeeId, 'CO', newBal);
  }

  Future<void> processYearEndCarryForward() async {
    Logger.info('Processing Year-End Carry Forward');
    if (kIsWeb) return;
    try {
      final db = await _dbService.database;
      final employees = await db.query('employees', where: 'status = ?', whereArgs: ['Active']);
      
      for (var emp in employees) {
         String empId = emp['id'].toString();
         
         // EL Carry forward
         double elBal = await getAvailableBalance(empId, 'EL');
         double elCarry = elBal > 30.0 ? 30.0 : elBal;
         final elEntry = LeaveLedgerEntry(id: _uuid.v4(), employeeId: empId, leaveType: 'EL', transactionType: 'CARRY_FORWARD', days: elCarry, balanceAfter: elCarry, policyVersion: '1.0', timestamp: DateTime.now());
         await logLedgerEntry(elEntry);
         await _updateBalanceCache(empId, 'EL', elCarry);
         
         // CL and SL Reset to Zero
         double clBal = await getAvailableBalance(empId, 'CL');
         if (clBal > 0) {
            final clEntry = LeaveLedgerEntry(id: _uuid.v4(), employeeId: empId, leaveType: 'CL', transactionType: 'EXPIRE', days: clBal, balanceAfter: 0, policyVersion: '1.0', timestamp: DateTime.now());
            await logLedgerEntry(clEntry);
            await _updateBalanceCache(empId, 'CL', 0);
         }
         
         double slBal = await getAvailableBalance(empId, 'SL');
         if (slBal > 0) {
            final slEntry = LeaveLedgerEntry(id: _uuid.v4(), employeeId: empId, leaveType: 'SL', transactionType: 'EXPIRE', days: slBal, balanceAfter: 0, policyVersion: '1.0', timestamp: DateTime.now());
            await logLedgerEntry(slEntry);
            await _updateBalanceCache(empId, 'SL', 0);
         }
      }
    } catch (e) {
      Logger.error('Carry forward error', e);
    }
  }

  String _mapLeaveTypeToString(String typeString) {
     if (typeString.contains('sick')) return 'SL';
     if (typeString.contains('casual')) return 'CL';
     if (typeString.contains('maternity')) return 'ML';
     if (typeString.contains('paternity')) return 'PL';
     if (typeString.contains('paid')) return 'EL';
     if (typeString.contains('compensatory')) return 'CO';
     if (typeString.contains('bereavement')) return 'BL';
     if (typeString.contains('marriage')) return 'ML2';
     if (typeString.contains('study')) return 'STDL';
     if (typeString.contains('sabbatical')) return 'SABL';
     if (typeString.contains('unpaid')) return 'LWP';
     if (typeString.contains('birthday')) return 'BTHL';
     if (typeString.contains('adoption')) return 'ADPL';
     if (typeString.contains('voting')) return 'VOTL';
     if (typeString.contains('emergency')) return 'EML';
     return 'EL';
  }

}
