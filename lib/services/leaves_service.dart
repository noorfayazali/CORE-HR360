import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:hr360/services/unified_database_service.dart';
import 'package:hr360/services/validation_service.dart'; // Added
import 'package:hr360/services/audit_service.dart'; // Added
import 'package:hr360/models/audit_log.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import 'package:hr360/services/notification_service.dart';

import 'package:hr360/models/leave_config.dart';

class LeavesService {
  final UnifiedDatabaseService _databaseService = UnifiedDatabaseService();
  final ValidationService _validationService = ValidationService(); // Added
  final AuditService _auditService = AuditService(); // Added
  final NotificationService _notificationService = NotificationService(); // Added
  final Uuid _uuid = const Uuid();

  Future<void> initialize() async {
    if (kIsWeb) return;
    // UnifiedDatabaseService is already initialized in main
  }

  Future<void> applyLeave({
    required String employeeId,
    required String type,
    required DateTime startDate,
    required DateTime endDate,
    required int totalDays,
    required String reason,
  }) async {
    // 1. Validation
    await _validationService.validateLeaveRequest(
      employeeId: employeeId, 
      startDate: startDate, 
      endDate: endDate, 
      leaveType: type
    );

    // 2. Logic (Unified for Web and Desktop using sqflite_common_ffi_web)
    final leaveId = _uuid.v4();
    final now = DateTime.now().toIso8601String();

    String orgId = 'default_org';
    if (!kIsWeb) {
      final db = await _databaseService.database;
      final empRes = await db.query('employees', columns: ['organization_id', 'organizationId'], where: 'id = ?', whereArgs: [employeeId]);
      if (empRes.isNotEmpty) {
         orgId = (empRes.first['organization_id'] ?? empRes.first['organizationId'] ?? 'default_org').toString();
      }
    }

    final leaveData = {
      'id': leaveId,
      'employee_id': employeeId,
      'organization_id': orgId,
      'leave_type': type,
      'start_date': startDate.toIso8601String(),
      'end_date': endDate.toIso8601String(),
      'status': 'pending',
      'created_at': now,
      'appliedAt': now, // For compat with web getLeavesByEmployee
      'employeeId': employeeId, // For compat with web getLeavesByEmployee
    };

    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      final leavesJson = prefs.getStringList('leaves') ?? [];
      leavesJson.add(jsonEncode(leaveData));
      await prefs.setStringList('leaves', leavesJson);
    } else {
      final db = await _databaseService.database;
      await db.insert('leave_requests', leaveData);
    }
    
    // 3. Audit
    await _auditService.logAction(
      userId: employeeId,
      userEmail: 'employee', 
      action: AuditAction.create, 
      entityType: 'LeaveRequest', 
      entityId: leaveId,
      description: 'Leave applied: $type from $startDate to $endDate'
    );

    // 4. Notify HR
    try {
      List<Map<String, dynamic>> hrUsers = [];
      if (!kIsWeb) {
        final db = await _databaseService.database;
        hrUsers = await db.query('users', where: 'role = ? OR role = ?', whereArgs: ['hr', 'admin']);
      }
      for (final hr in hrUsers) {
        await _notificationService.sendNotification(
          recipientId: hr['id'] as String,
          title: 'New Leave Request',
          message: 'An employee has requested $type leave from $startDate to $endDate.',
          type: 'Info',
          referenceId: leaveId,
        );
      }
    } catch (e) {
      // fail silently
    }
  }

  Future<List<Map<String, dynamic>>> getLeavesByEmployee(
      String employeeId) async {
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      final leavesJson = prefs.getStringList('leaves') ?? [];
      final leaves =
          leavesJson.map((e) => jsonDecode(e) as Map<String, dynamic>).toList();
      final filteredLeaves =
          leaves.where((leave) => leave['employeeId'] == employeeId).toList();
      filteredLeaves.sort((a, b) => b['appliedAt'].compareTo(a['appliedAt']));
      return filteredLeaves;
    } else {
      return await _databaseService.db.query(
        'leaves',
        where: 'employeeId = ?',
        whereArgs: [employeeId],
        orderBy: 'appliedAt DESC',
      );
    }
  }

  // Enhanced methods for leave management

  Future<void> approveLeave(String leaveId, String approvedBy) async {
    if (kIsWeb) {
      // Web stub ... (omitted for brevity, keeping existing stub or updating simplified)
       // ... existing web logic ...
       final prefs = await SharedPreferences.getInstance();
       // ... (keeping original web logic structure for safety, or just delegate if you want)
       // For now, focusing on the requested "Enterprise" logic which implies Backend/DB.
       // The user IS on Windows (Desktop), so the "else" block is key.
       // Retaining web stub to avoid compilation errors but not implementing complex splitting there.
      final leavesJson = prefs.getStringList('leaves') ?? [];
      final leaves =
          leavesJson.map((e) => jsonDecode(e) as Map<String, dynamic>).toList();

      final updatedLeaves = leaves.where((leave) => true).map((leave) {
        if (leave['id'] == leaveId) {
          return {
            ...leave,
            'status': 'approved',
            'approvedBy': approvedBy,
            'approvedAt': DateTime.now().toIso8601String(),
            'updatedAt': DateTime.now().toIso8601String(),
          };
        }
        return leave;
      }).toList();

      final updatedLeavesJson =
          updatedLeaves.map((e) => jsonEncode(e)).toList();
      await prefs.setStringList('leaves', updatedLeavesJson);
      return;

    } else {
      // Database Logic
      final db = await _databaseService.database;
      
      // 1. Fetch Leave Details
      final leaveRes = await db.query('leaves', where: 'id = ?', whereArgs: [leaveId]);
      if (leaveRes.isEmpty) return;
      final leave = leaveRes.first;
      
      final String empId = leave['employeeId'] as String;
      final String type = leave['type'] as String;
      final int requestedDays = leave['totalDays'] as int;
      final DateTime startDate = DateTime.parse(leave['startDate'] as String);
      final DateTime endDate = DateTime.parse(leave['endDate'] as String);

      if (type == 'LOP') {
          // Already LOP, just approve
          await _updateLeaveStatus(leaveId, 'Approved', approvedBy);
          return;
      }

      // 2. Fetch Balance
      final balanceRes = await db.query('leave_balances', where: 'employeeId = ?', whereArgs: [empId]);
      double quota = 0;
      double used = 0;
      String? quotaCol;
      String? usedCol;

      // Map type to columns
      String normalized = type.toLowerCase();
      if (normalized.startsWith('leavetype.')) normalized = normalized.replaceAll('leavetype.', '');

      if (normalized.contains('sick')) { quotaCol = 'sickLeave'; usedCol = 'usedSickLeave'; }
      else if (normalized.contains('casual') || normalized.contains('personal')) { quotaCol = 'personalLeave'; usedCol = 'usedPersonalLeave'; }
      else if (normalized.contains('maternity')) { quotaCol = 'maternityLeave'; usedCol = 'usedMaternityLeave'; }
      else if (normalized.contains('paternity')) { quotaCol = 'paternityLeave'; usedCol = 'usedPaternityLeave'; }
      else if (normalized.contains('paid') || normalized.contains('annual')) { quotaCol = 'annualLeave'; usedCol = 'usedAnnualLeave'; }

      if (quotaCol == null || usedCol == null) {
        // Unmapped types like Marriage, Study, Emergency, etc.
        // Assume infinite or dynamically handled balance, just approve.
        await _updateLeaveStatus(leaveId, 'Approved', approvedBy);
        return;
      }

      if (balanceRes.isNotEmpty) {
         quota = (balanceRes.first[quotaCol] as num?)?.toDouble() ?? 0.0;
         used = (balanceRes.first[usedCol] as num?)?.toDouble() ?? 0.0;
      }

      double available = quota - used;

      // 3. Logic
      if (available >= requestedDays) {
        // Sufficient Balance
        await _updateBalance(empId, usedCol, used + requestedDays);
        await _updateLeaveStatus(leaveId, 'Approved', approvedBy);
      } else if (available <= 0) {
        // No Balance -> Convert to LOP
        await db.update('leaves', {
          'type': 'LOP',
          'status': 'Approved',
          'approvedBy': approvedBy,
          'approvedAt': DateTime.now().toIso8601String(),
          'rejectionReason': 'Insufficient Balance - Converted to LOP', // Storing note here
          'updatedAt': DateTime.now().toIso8601String(),
        }, where: 'id = ?', whereArgs: [leaveId]);
      } else {
        // Partial Balance -> Split
        // 1. Update Original to 'available' days (Paid)
        final int paidDays = available.toInt();
        final int lopDays = requestedDays - paidDays;

        if (paidDays > 0) {
             final newEndDate = startDate.add(Duration(days: paidDays - 1));
             await db.update('leaves', {
                'endDate': newEndDate.toIso8601String(),
                'totalDays': paidDays,
                'status': 'Approved',
                'approvedBy': approvedBy,
                'approvedAt': DateTime.now().toIso8601String(),
                 // 'updatedAt' handled
             }, where: 'id = ?', whereArgs: [leaveId]);
             await _updateBalance(empId, usedCol, used + paidDays);

             // 2. Create New LOP Leave
             final lopStartDate = startDate.add(Duration(days: paidDays));
             final lopData = {
                'id': _uuid.v4(),
                'employeeId': empId,
                'type': 'LOP',
                'startDate': lopStartDate.toIso8601String(),
                'endDate': endDate.toIso8601String(),
                'totalDays': lopDays,
                'reason': '${leave['reason']} (Excess LOP)',
                'status': 'Approved',
                'approvedBy': approvedBy,
                'approvedAt': DateTime.now().toIso8601String(),
                'appliedAt': DateTime.now().toIso8601String(),
                'createdAt': DateTime.now().toIso8601String(),
             };
             await db.insert('leaves', lopData);
        } else {
             // Edge case: available < 1 (e.g. 0.5) - treat as LOP or handle properly
             // For simplicity, convert all to LOP if < 1 day available
             await db.update('leaves', {
                'type': 'LOP',
                'status': 'Approved',
                'approvedBy': approvedBy
             }, where: 'id = ?', whereArgs: [leaveId]);
        }
      }
    }
  }

  Future<void> _updateLeaveStatus(String id, String status, String approvedBy) async {
      final db = await _databaseService.database;
      await db.update('leaves', {
          'status': status,
          'approvedBy': approvedBy,
          'approvedAt': DateTime.now().toIso8601String(),
          'updatedAt': DateTime.now().toIso8601String(),
      }, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> _updateBalance(String empId, String column, double newValue) async {
      final db = await _databaseService.database;
      // Check if row exists
      final check = await db.query('leave_balances', where: 'employeeId = ?', whereArgs: [empId]);
      if (check.isEmpty) {
         // Create default row? or Insert
         await db.insert('leave_balances', {'employeeId': empId, column: newValue});
      } else {
         await db.update('leave_balances', {column: newValue}, where: 'employeeId = ?', whereArgs: [empId]);
      }
  }

  Future<void> rejectLeave(
      String leaveId, String rejectedBy, String rejectionReason) async {
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      final leavesJson = prefs.getStringList('leaves') ?? [];
      final leaves =
          leavesJson.map((e) => jsonDecode(e) as Map<String, dynamic>).toList();

      final updatedLeaves = leaves.map((leave) {
        if (leave['id'] == leaveId) {
          return {
            ...leave,
            'status': 'rejected',
            'rejectionReason': rejectionReason,
            'updatedAt': DateTime.now().toIso8601String(),
          };
        }
        return leave;
      }).toList();

      final updatedLeavesJson =
          updatedLeaves.map((e) => jsonEncode(e)).toList();
      await prefs.setStringList('leaves', updatedLeavesJson);
    } else {
      await _databaseService.rejectLeave(leaveId, rejectedBy, rejectionReason);
    }
  }

  Future<List<Map<String, dynamic>>> getPendingLeaves() async {
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      final leavesJson = prefs.getStringList('leaves') ?? [];
      final leaves =
          leavesJson.map((e) => jsonDecode(e) as Map<String, dynamic>).toList();
      final pendingLeaves =
          leaves.where((leave) => leave['status'] == 'pending').toList();
      pendingLeaves.sort((a, b) => b['appliedAt'].compareTo(a['appliedAt']));
      return pendingLeaves;
    } else {
      return await _databaseService.getPendingLeaves();
    }
  }

  Future<List<Map<String, dynamic>>> getAllLeaves({String? organizationId}) async {
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      final leavesJson = prefs.getStringList('leaves') ?? [];
      final leaves =
          leavesJson.map((e) => jsonDecode(e) as Map<String, dynamic>).toList();
      var filtered = leaves;
      if (organizationId != null) {
        filtered = leaves.where((leave) => leave['organizationId'] == organizationId).toList();
      }
      filtered.sort((a, b) => b['appliedAt'].compareTo(a['appliedAt']));
      return filtered;
    } else {
      if (organizationId != null) {
        return await _databaseService.db.query(
          'leaves',
          where: 'organizationId = ? OR organization_id = ?',
          whereArgs: [organizationId, organizationId],
          orderBy: 'appliedAt DESC',
        );
      }
      return await _databaseService.db.query(
        'leaves',
        orderBy: 'appliedAt DESC',
      );
    }
  }

  Future<Map<String, dynamic>?> getLeaveById(String leaveId) async {
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      final leavesJson = prefs.getStringList('leaves') ?? [];
      final leaves =
          leavesJson.map((e) => jsonDecode(e) as Map<String, dynamic>).toList();
      try {
        return leaves.firstWhere((leave) => leave['id'] == leaveId);
      } catch (e) {
        return null;
      }
    } else {
      final result = await _databaseService.db.query(
        'leaves',
        where: 'id = ?',
        whereArgs: [leaveId],
      );
      return result.isNotEmpty ? result.first : null;
    }
  }
  // --- Configurable Leave Types & Holidays ---

  Future<void> createLeaveType(LeaveType type) async {
    if (kIsWeb) return; // Web stub not fully implemented for this
    final db = await _databaseService.database;
    await db.insert('leave_types', type.toJson());
  }

  Future<List<LeaveType>> getLeaveTypes() async {
    if (kIsWeb) return []; 
    final db = await _databaseService.database;
    final maps = await db.query('leave_types');
    return maps.map((e) => LeaveType.fromJson(e)).toList();
  }

  Future<void> addHoliday(Holiday holiday) async {
    if (kIsWeb) return;
    final db = await _databaseService.database;
    await db.insert('holidays', holiday.toJson());
  }

  Future<List<Holiday>> getHolidays(int year) async {
    if (kIsWeb) return [];
    final db = await _databaseService.database;
    final maps = await db.query('holidays', where: 'year = ?', whereArgs: [year], orderBy: 'date ASC');
    return maps.map((e) => Holiday.fromJson(e)).toList();
  }

  // --- Wrappers for Employee Self Service Portal ---

  Future<void> applyForLeave(String employeeId, DateTime start, DateTime end, String reason, {required String leaveType}) async {
    final difference = end.difference(start).inDays + 1;
    await applyLeave(
      employeeId: employeeId,
      type: leaveType,
      startDate: start,
      endDate: end,
      totalDays: difference > 0 ? difference : 1,
      reason: reason,
    );
  }
  
  Future<List<Map<String, dynamic>>> getLeaves() async {
    if (kIsWeb) return []; // Stub
    final db = await _databaseService.database;
    return await db.query('leaves', orderBy: 'appliedAt DESC');
  }
}
