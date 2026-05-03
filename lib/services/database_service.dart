import 'dart:io' show Platform;
import 'package:sqflite/sqflite.dart' as sqflite;
import 'package:path/path.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

// Conditional imports for desktop platforms
import 'package:sqflite_common_ffi/sqflite_ffi.dart' if (dart.library.io) 'package:sqflite_common_ffi/sqflite_ffi.dart';

// Platform detection getters
bool get isWindows => !kIsWeb && Platform.isWindows;
bool get isLinux => !kIsWeb && Platform.isLinux;
bool get isMacOS => !kIsWeb && Platform.isMacOS;

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  factory DatabaseService() => _instance;
  DatabaseService._internal();

  Database? _db;
  
  bool _isInitialized = false;

  Future<void> initialize() async {
    if (_isInitialized) {
      return;
    }
    
    try {
      // Check if we're on a desktop platform
      final isDesktop = isWindows || isLinux || isMacOS;
      
      DatabaseFactory databaseFactory;
      
      if (isDesktop) {
        // Use FFI for desktop platforms
        sqfliteFfiInit();
        databaseFactory = databaseFactoryFfi;
      } else {
        // For mobile and web platforms, use the default database factory
        databaseFactory = sqflite.databaseFactory;
      }
      
      final dbPath = await databaseFactory.getDatabasesPath();
      final path = join(dbPath, 'hr360.db');
      _db = await databaseFactory.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: _onCreate,
          onUpgrade: _onUpgrade,
        ),
      );
      
      _isInitialized = true;
    } catch (e) {
      throw Exception('Failed to initialize database: $e');
    }
  }

  Future<void> _onCreate(Database db, int version) async {
    // Users table
    await db.execute('''
      CREATE TABLE users (
        id TEXT PRIMARY KEY,
        email TEXT UNIQUE,
        passwordHash TEXT,
        role TEXT,
        firstName TEXT,
        lastName TEXT,
        status TEXT,
        profilePicture TEXT,
        phoneNumber TEXT,
        createdAt TEXT,
        updatedAt TEXT,
        twoFactorEnabled INTEGER,
        lastLoginAt TEXT
      )
    ''');

    // Employees table
    await db.execute('''
      CREATE TABLE employees (
        id TEXT PRIMARY KEY,
        userId TEXT,
        employeeId TEXT,
        firstName TEXT,
        lastName TEXT,
        email TEXT,
        phoneNumber TEXT,
        dateOfBirth TEXT,
        gender TEXT,
        maritalStatus TEXT,
        address TEXT,
        city TEXT,
        state TEXT,
        postalCode TEXT,
        country TEXT,
        department TEXT,
        designation TEXT,
        managerId TEXT,
        joiningDate TEXT,
        exitDate TEXT,
        employmentType TEXT,
        salary REAL,
        profilePicture TEXT,
        emergencyContactName TEXT,
        emergencyContactPhone TEXT,
        emergencyContactRelation TEXT,
        bankAccountNumber TEXT,
        bankName TEXT,
        bankBranch TEXT,
        ifscCode TEXT,
        panNumber TEXT,
        aadharNumber TEXT,
        pfNumber TEXT,
        esiNumber TEXT,
        documents TEXT,
        personalDetails TEXT,
        createdAt TEXT,
        updatedAt TEXT
      )
    ''');

    // Attendance table
    await db.execute('''
      CREATE TABLE attendance (
        id TEXT PRIMARY KEY,
        employeeId TEXT,
        date TEXT,
        checkInTime TEXT,
        checkOutTime TEXT,
        status TEXT,
        createdAt TEXT,
        updatedAt TEXT
      )
    ''');

    // Leaves table
    await db.execute('''
      CREATE TABLE leaves (
        id TEXT PRIMARY KEY,
        employeeId TEXT,
        type TEXT,
        startDate TEXT,
        endDate TEXT,
        totalDays INTEGER,
        reason TEXT,
        status TEXT,
        approvedBy TEXT,
        approvedAt TEXT,
        rejectionReason TEXT,
        attachments TEXT,
        appliedAt TEXT,
        createdAt TEXT,
        updatedAt TEXT
      )
    ''');

    // Payroll table
    await db.execute('''
      CREATE TABLE payroll (
        id TEXT PRIMARY KEY,
        employeeId TEXT,
        salary REAL,
        bonuses REAL,
        deductions REAL,
        netPay REAL,
        payPeriodStart TEXT,
        payPeriodEnd TEXT,
        paymentDate TEXT,
        createdAt TEXT,
        updatedAt TEXT
      )
    ''');

    // Recruitment table
    await db.execute('''
      CREATE TABLE recruitment (
        id TEXT PRIMARY KEY,
        position TEXT,
        department TEXT,
        jobDescription TEXT,
        requirements TEXT,
        status TEXT,
        createdAt TEXT,
        updatedAt TEXT
      )
    ''');

    // Performance table
    await db.execute('''
      CREATE TABLE performance (
        id TEXT PRIMARY KEY,
        employeeId TEXT,
        reviewPeriodStart TEXT,
        reviewPeriodEnd TEXT,
        rating INTEGER,
        comments TEXT,
        createdAt TEXT,
        updatedAt TEXT
      )
    ''');

    // Reports table
    await db.execute('''
      CREATE TABLE reports (
        id TEXT PRIMARY KEY,
        title TEXT,
        content TEXT,
        createdAt TEXT,
        updatedAt TEXT
      )
    ''');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Handle database upgrades here
  }

  Database get db {
    if (_db == null) {
      throw Exception('Database not initialized');
    }
    return _db!;
  }

  // Enhanced CRUD methods with error handling

  Future<void> insertUser(Map<String, dynamic> user) async {
    try {
      await db.insert('users', user);
    } catch (e) {
      throw Exception('Failed to insert user: ${e.toString()}');
    }
  }

  Future<Map<String, dynamic>?> getUserById(String id) async {
    try {
      final result = await db.query('users', where: 'id = ?', whereArgs: [id]);
      return result.isNotEmpty ? result.first : null;
    } catch (e) {
      throw Exception('Failed to get user: ${e.toString()}');
    }
  }

  Future<List<Map<String, dynamic>>> getAllUsers() async {
    try {
      return await db.query('users');
    } catch (e) {
      throw Exception('Failed to get users: ${e.toString()}');
    }
  }

  Future<void> updateUser(String id, Map<String, dynamic> user) async {
    try {
      await db.update('users', user, where: 'id = ?', whereArgs: [id]);
    } catch (e) {
      throw Exception('Failed to update user: ${e.toString()}');
    }
  }

  Future<void> deleteUser(String id) async {
    try {
      await db.delete('users', where: 'id = ?', whereArgs: [id]);
    } catch (e) {
      throw Exception('Failed to delete user: ${e.toString()}');
    }
  }

  // Enhanced CRUD methods for employees

  Future<void> insertEmployee(Map<String, dynamic> employee) async {
    try {
      await db.insert('employees', employee);
    } catch (e) {
      throw Exception('Failed to insert employee: ${e.toString()}');
    }
  }

  Future<Map<String, dynamic>?> getEmployeeById(String id) async {
    try {
      final result = await db.query('employees', where: 'id = ?', whereArgs: [id]);
      return result.isNotEmpty ? result.first : null;
    } catch (e) {
      throw Exception('Failed to get employee: ${e.toString()}');
    }
  }

  Future<List<Map<String, dynamic>>> getAllEmployees() async {
    try {
      return await db.query('employees');
    } catch (e) {
      throw Exception('Failed to get employees: ${e.toString()}');
    }
  }

  Future<void> updateEmployee(String id, Map<String, dynamic> employee) async {
    try {
      await db.update('employees', employee, where: 'id = ?', whereArgs: [id]);
    } catch (e) {
      throw Exception('Failed to update employee: ${e.toString()}');
    }
  }

  Future<void> deleteEmployee(String id) async {
    try {
      await db.delete('employees', where: 'id = ?', whereArgs: [id]);
    } catch (e) {
      throw Exception('Failed to delete employee: ${e.toString()}');
    }
  }

  // Enhanced CRUD methods for leaves with approve/reject functionality

  Future<void> approveLeave(String leaveId, String approvedBy) async {
    try {
      await db.update(
        'leaves',
        {
          'status': 'approved',
          'approvedBy': approvedBy,
          'approvedAt': DateTime.now().toIso8601String(),
          'updatedAt': DateTime.now().toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [leaveId],
      );
    } catch (e) {
      throw Exception('Failed to approve leave: ${e.toString()}');
    }
  }

  Future<void> rejectLeave(String leaveId, String rejectedBy, String rejectionReason) async {
    try {
      await db.update(
        'leaves',
        {
          'status': 'rejected',
          'rejectionReason': rejectionReason,
          'updatedAt': DateTime.now().toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [leaveId],
      );
    } catch (e) {
      throw Exception('Failed to reject leave: ${e.toString()}');
    }
  }

  Future<List<Map<String, dynamic>>> getPendingLeaves() async {
    try {
      return await db.query(
        'leaves',
        where: 'status = ?',
        whereArgs: ['pending'],
        orderBy: 'appliedAt DESC',
      );
    } catch (e) {
      throw Exception('Failed to get pending leaves: ${e.toString()}');
    }
  }

  // Enhanced CRUD methods for payroll

  Future<void> generatePayroll({
    required String employeeId,
    required double baseSalary,
    double? bonuses,
    double? deductions,
  }) async {
    try {
      final bonusesAmount = bonuses ?? 0;
      final deductionsAmount = deductions ?? 0;
      final netPay = baseSalary + bonusesAmount - deductionsAmount;

      final now = DateTime.now();
      final firstDayOfMonth = DateTime(now.year, now.month, 1);
      final lastDayOfMonth = DateTime(now.year, now.month + 1, 0);

      final payrollId = DateTime.now().millisecondsSinceEpoch.toString();
      final payrollData = {
        'id': payrollId,
        'employeeId': employeeId,
        'salary': baseSalary,
        'bonuses': bonusesAmount,
        'deductions': deductionsAmount,
        'netPay': netPay,
        'payPeriodStart': firstDayOfMonth.toIso8601String(),
        'payPeriodEnd': lastDayOfMonth.toIso8601String(),
        'paymentDate': lastDayOfMonth.toIso8601String(),
        'createdAt': DateTime.now().toIso8601String(),
        'updatedAt': DateTime.now().toIso8601String(),
      };

      await db.insert('payroll', payrollData);
    } catch (e) {
      throw Exception('Failed to generate payroll: ${e.toString()}');
    }
  }

  // CRUD methods for attendance

  Future<void> markAttendance({
    required String employeeId,
    required DateTime date,
    required String status,
    String? checkInTime,
    String? checkOutTime,
  }) async {
    try {
      final attendanceId = DateTime.now().millisecondsSinceEpoch.toString();
      final attendanceData = {
        'id': attendanceId,
        'employeeId': employeeId,
        'date': date.toIso8601String(),
        'checkInTime': checkInTime,
        'checkOutTime': checkOutTime,
        'status': status,
        'createdAt': DateTime.now().toIso8601String(),
        'updatedAt': DateTime.now().toIso8601String(),
      };

      await db.insert('attendance', attendanceData);
    } catch (e) {
      throw Exception('Failed to mark attendance: ${e.toString()}');
    }
  }

  Future<List<Map<String, dynamic>>> getAttendanceByEmployee(String employeeId) async {
    try {
      return await db.query(
        'attendance',
        where: 'employeeId = ?',
        whereArgs: [employeeId],
        orderBy: 'date DESC',
      );
    } catch (e) {
      throw Exception('Failed to get attendance: ${e.toString()}');
    }
  }

  // Utility methods for reports and analytics

  Future<Map<String, dynamic>> getDashboardStats() async {
    try {
      final employeeCount = sqflite.Sqflite.firstIntValue(
        await db.rawQuery('SELECT COUNT(*) FROM employees'),
      ) ?? 0;

      final pendingLeaves = sqflite.Sqflite.firstIntValue(
        await db.rawQuery('SELECT COUNT(*) FROM leaves WHERE status = ?', ['pending']),
      ) ?? 0;

      final totalPayroll = sqflite.Sqflite.firstIntValue(
        await db.rawQuery('SELECT COUNT(*) FROM payroll'),
      ) ?? 0;

      return {
        'totalEmployees': employeeCount,
        'pendingLeaves': pendingLeaves,
        'totalPayrollRecords': totalPayroll,
      };
    } catch (e) {
      throw Exception('Failed to get dashboard stats: ${e.toString()}');
    }
  }
}
