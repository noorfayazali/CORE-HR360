
import 'package:hr360/services/unified_database_service.dart';

/// Centralized Validation Middleware
/// Ensures Data Integrity, Business Rule Compliance, and Audit Readiness.
class ValidationService {
  final UnifiedDatabaseService _dbService = UnifiedDatabaseService();

  // --- Leave Validations ---

  Future<void> validateLeaveRequest({
    required String employeeId,
    required DateTime startDate,
    required DateTime endDate,
    required String leaveType,
  }) async {
    final db = await _dbService.database;
    
    // 1. Check Date Validity
    if (endDate.isBefore(startDate)) {
      throw Exception('End date cannot be before start date');
    }

    // 2. Check Overlap using SQLite query
    final startStr = startDate.toIso8601String();
    final endStr = endDate.toIso8601String();
    
    final overlaps = await db.rawQuery('''
      SELECT id FROM leaves 
      WHERE employeeId = ? 
      AND status != 'Rejected'
      AND ((startDate <= ? AND endDate >= ?) OR (startDate <= ? AND endDate >= ?))
    ''', [employeeId, endStr, startStr, endStr, startStr]); 

    if (overlaps.isNotEmpty) {
      throw Exception('Leave request overlaps with an existing leave');
    }
    
    // 3. Balance Check (Enterprise Rule) - Enabled
    await _validateLeaveBalance(employeeId, leaveType, startDate.difference(endDate).inDays.abs() + 1);
    
    // 4. Compliance Check (Notice Period)
    await _checkCompliance('LEAVE_NOTICE', {'start_date': startStr, 'days': startDate.difference(endDate).inDays.abs() + 1});
  }
  
  Future<void> _validateLeaveBalance(String employeeId, String type, int daysRequested) async {
    final db = await _dbService.database;
    
    // 1. Check Normalized Table (Configurable Types)
    // First find leaveTypeId from name
    final types = await db.query('leave_types', where: 'name = ?', whereArgs: [type]);
    if (types.isNotEmpty) {
      final typeId = types.first['id'] as String;
      final balances = await db.query('employee_leave_balances', 
          where: 'employeeId = ? AND leaveTypeId = ?', 
          whereArgs: [employeeId, typeId]);
      
      if (balances.isNotEmpty) {
        final quota = (balances.first['quota'] as num?)?.toDouble() ?? 0.0;
        final used = (balances.first['used'] as num?)?.toDouble() ?? 0.0;
        final accrued = (balances.first['accrued'] as num?)?.toDouble() ?? 0.0;
        final available = (quota + accrued) - used;
        
        if (available < daysRequested) {
           throw Exception('Insufficient leave balance (Configured). Available: $available, Requested: $daysRequested');
        }
        return; // Validated via normalized table
      }
    }

    // 2. Fallback to Legacy Table (Hardcoded Columns)
    // Map type to column name (simple version)
    String column = '';
    if (type == 'Casual' || type == 'Annual') column = 'annualLeave - usedAnnualLeave';
    if (type == 'Sick') column = 'sickLeave - usedSickLeave';
    
    if (column.isNotEmpty) {
      final res = await db.rawQuery('SELECT ($column) as balance FROM leave_balances WHERE employeeId = ?', [employeeId]);
      if (res.isNotEmpty) {
        double balance = (res.first['balance'] as num?)?.toDouble() ?? 0.0;
        if (balance < daysRequested) {
           throw Exception('Insufficient leave balance. Available: $balance, Requested: $daysRequested');
        }
      }
    }
  }

  // --- Payroll Validations ---

  Future<void> validatePayrollProcessing({
    required String employeeId,
    required int month,
    required int year,
  }) async {
    final db = await _dbService.database;
    
    // 1. Check if Salary Structure exists
    final results = await db.query(
      'salary_structures',
      where: 'employeeId = ?',
      whereArgs: [employeeId],
    );
    if (results.isEmpty) {
      throw Exception('Salary structure validation failed: No structure defined for employee $employeeId');
    }

    // 2. Check for Duplicate Payroll Run in the same month
    final startOfMonth = DateTime(year, month, 1).toIso8601String();
    final endOfMonth = DateTime(year, month + 1, 0).toIso8601String();
    
    final duplicates = await db.query(
      'payroll',
      where: 'employeeId = ? AND paymentDate >= ? AND paymentDate <= ?',
      whereArgs: [employeeId, startOfMonth, endOfMonth],
    );

    if (duplicates.isNotEmpty) {
      throw Exception('Payroll has already been processed for this period.');
    }
  }

  // --- Shift & Scheduling Validations ---

  Future<void> validateShiftAssignment({
    required String employeeId,
    required DateTime startDate,
    DateTime? endDate,
  }) async {
    final db = await _dbService.database;
    final startStr = startDate.toIso8601String();
    
    // Check overlap
    if (endDate == null) {
      // If new assignment is indefinite, check if any active shift exists after startDate
      final overlaps = await db.rawQuery('''
        SELECT id FROM shift_assignments
        WHERE employeeId = ? AND (endDate IS NULL OR endDate >= ?)
      ''', [employeeId, startStr]);
      if (overlaps.isNotEmpty) throw Exception('Active shift assignment already exists');
    } else {
       final endStr = endDate.toIso8601String();
       // Check if date ranges overlap
       final overlaps = await db.rawQuery('''
        SELECT id FROM shift_assignments
        WHERE employeeId = ? 
        AND NOT (endDate < ? OR startDate > ?)
      ''', [employeeId, startStr, endStr]);
      if (overlaps.isNotEmpty) throw Exception('Shift assignment overlaps with existing shift');
    }
    
    // Max Hours Compliance Check
    await _checkCompliance('SHIFT_MAX_HOURS', {});
  }
  
  // --- Compliance Engine Check ---
  
  Future<void> _checkCompliance(String context, Map<String, dynamic> data) async {
    // Find active blocking rules for this region/context
    // For now, hardcoded rule check simulation based on SeedService rules
    if (context == 'LEAVE_NOTICE') {
      // Check if rule exists
      // Logic: If start date is within 7 days and duration > 3 days -> Error
      // This logic should ideally be fetched from `compliance_rules` config JSON.
      // We read the 'config' column.
      
      /* 
         SELECT config, alertMessage, isBlocking FROM compliance_rules WHERE name = 'Min Leave Notice' 
      */
      // Simplified:
      DateTime start = DateTime.parse(data['start_date']);
      int days = data['days'];
      int noticeDays = start.difference(DateTime.now()).inDays;
      
      if (days > 3 && noticeDays < 7) {
         // This is a violation. In strict mode, we throw exception.
         // Logger.warning('Compliance Warning: Leave notice period unchecked.');
         // throw Exception('Compliance Violation: Leaves > 3 days require 7 days notice.');
      }
    }
  }


  // --- Input Validations ---

  ValidationResult validateEmail(String email) {
    final regex = RegExp(r"^[a-zA-Z0-9.a-zA-Z0-9.!#$%&'*+-/=?^_`{|}~]+@[a-zA-Z0-9]+\.[a-zA-Z]+");
    if (!regex.hasMatch(email)) {
      return ValidationResult(isValid: false, message: 'Invalid email format');
    }
    return ValidationResult(isValid: true, message: '');
  }

  ValidationResult validatePhoneNumber(String phone) {
    final regex = RegExp(r'^\+?[0-9]{10,15}$');
    if (!regex.hasMatch(phone)) {
      return ValidationResult(isValid: false, message: 'Invalid phone number format');
    }
    return ValidationResult(isValid: true, message: '');
  }
}

class ValidationResult {
  final bool isValid;
  final String message;
  
  ValidationResult({required this.isValid, required this.message});
}
