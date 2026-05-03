import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:hr360/services/unified_database_service.dart';
import 'package:hr360/utils/logger.dart';

/// Database optimization service for HR360
/// Provides performance monitoring, indexing, and optimization utilities
class DatabaseOptimizer {
  static const String _databaseName = 'hr360.db';
  static const int _databaseVersion = 2; // Increment for migrations
  
  Database? _database;

  /// Get optimized database instance
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initOptimizedDatabase();
    return _database!;
  }

  /// Initialize database with optimizations
  Future<Database> _initOptimizedDatabase() async {
    final unifiedService = UnifiedDatabaseService();
    // Use the central unified service to get the correctly initialized database
    final db = await unifiedService.database;
    
    // Ensure our optimized schema exists
    await _onCreateOptimized(db, _databaseVersion);
    return db;
  }

  /// Create optimized database schema
  Future<void> _onCreateOptimized(Database db, int version) async {
    // Create all existing tables with optimizations
    await _createOptimizedTables(db);
    await _createIndexes(db);
    await _createViews(db);
  }



  /// Create optimized table structures
  Future<void> _createOptimizedTables(Database db) async {
    // Users table with optimizations
    await db.execute('''
      CREATE TABLE IF NOT EXISTS users (
        id TEXT PRIMARY KEY,
        email TEXT UNIQUE NOT NULL,
        password_hash TEXT NOT NULL,
        role TEXT NOT NULL,
        first_name TEXT,
        last_name TEXT,
        status TEXT DEFAULT 'active',
        profile_picture TEXT,
        phone_number TEXT,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        updated_at TEXT DEFAULT CURRENT_TIMESTAMP,
        last_login_at TEXT,
        failed_login_attempts INTEGER DEFAULT 0,
        locked_until TEXT
      )
    ''');

    // Employees table with optimizations
    await db.execute('''
      CREATE TABLE IF NOT EXISTS employees (
        id TEXT PRIMARY KEY,
        user_id TEXT UNIQUE,
        employee_id TEXT UNIQUE NOT NULL,
        first_name TEXT NOT NULL,
        last_name TEXT NOT NULL,
        email TEXT UNIQUE NOT NULL,
        phone_number TEXT,
        date_of_birth TEXT,
        gender TEXT,
        marital_status TEXT,
        address TEXT,
        city TEXT,
        state TEXT,
        postal_code TEXT,
        country TEXT,
        department TEXT,
        designation TEXT,
        manager_id TEXT,
        joining_date TEXT,
        exit_date TEXT,
        employment_type TEXT,
        salary REAL,
        profile_picture TEXT,
        emergency_contact_name TEXT,
        emergency_contact_phone TEXT,
        emergency_contact_relation TEXT,
        bank_account_number TEXT,
        bank_name TEXT,
        bank_branch TEXT,
        ifsc_code TEXT,
        pan_number TEXT,
        aadhar_number TEXT,
        pf_number TEXT,
        esi_number TEXT,
        documents TEXT,
        personal_details TEXT,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        updated_at TEXT DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (user_id) REFERENCES users (id),
        FOREIGN KEY (manager_id) REFERENCES employees (id)
      )
    ''');

    // Attendance table with optimizations
    await db.execute('''
      CREATE TABLE IF NOT EXISTS attendance (
        id TEXT PRIMARY KEY,
        employee_id TEXT NOT NULL,
        date TEXT NOT NULL,
        check_in_time TEXT,
        check_out_time TEXT,
        status TEXT DEFAULT 'present',
        location TEXT,
        notes TEXT,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        updated_at TEXT DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (employee_id) REFERENCES employees (id)
      )
    ''');

    // Leaves table with optimizations
    await db.execute('''
      CREATE TABLE IF NOT EXISTS leaves (
        id TEXT PRIMARY KEY,
        employee_id TEXT NOT NULL,
        type TEXT NOT NULL,
        start_date TEXT NOT NULL,
        end_date TEXT NOT NULL,
        total_days INTEGER NOT NULL,
        reason TEXT,
        status TEXT DEFAULT 'pending',
        approved_by TEXT,
        approved_at TEXT,
        rejection_reason TEXT,
        attachments TEXT,
        applied_at TEXT DEFAULT CURRENT_TIMESTAMP,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        updated_at TEXT DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (employee_id) REFERENCES employees (id),
        FOREIGN KEY (approved_by) REFERENCES employees (id)
      )
    ''');

    // Payroll table with optimizations
    await db.execute('''
      CREATE TABLE IF NOT EXISTS payroll (
        id TEXT PRIMARY KEY,
        employee_id TEXT NOT NULL,
        salary REAL NOT NULL,
        bonuses REAL DEFAULT 0,
        deductions REAL DEFAULT 0,
        net_pay REAL NOT NULL,
        pay_period_start TEXT NOT NULL,
        pay_period_end TEXT NOT NULL,
        payment_date TEXT,
        status TEXT DEFAULT 'pending',
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        updated_at TEXT DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (employee_id) REFERENCES employees (id)
      )
    ''');

    // Performance table with optimizations
    await db.execute('''
      CREATE TABLE IF NOT EXISTS performance (
        id TEXT PRIMARY KEY,
        employee_id TEXT NOT NULL,
        review_period TEXT NOT NULL,
        goals TEXT,
        achievements TEXT,
        ratings REAL,
        feedback TEXT,
        reviewed_by TEXT,
        reviewed_at TEXT DEFAULT CURRENT_TIMESTAMP,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        updated_at TEXT DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (employee_id) REFERENCES employees (id),
        FOREIGN KEY (reviewed_by) REFERENCES employees (id)
      )
    ''');
  }

  /// Create performance indexes
  Future<void> _createIndexes(Database db) async {
    // User indexes
    await db.execute('CREATE INDEX IF NOT EXISTS idx_users_email ON users(email)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_users_role ON users(role)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_users_status ON users(status)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_users_created_at ON users(created_at)');

    // Employee indexes
    await db.execute('CREATE INDEX IF NOT EXISTS idx_employees_employee_id ON employees(employee_id)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_employees_email ON employees(email)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_employees_department ON employees(department)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_employees_manager_id ON employees(manager_id)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_employees_joining_date ON employees(joining_date)');

    // Attendance indexes
    await db.execute('CREATE INDEX IF NOT EXISTS idx_attendance_employee_id ON attendance(employee_id)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_attendance_date ON attendance(date)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_attendance_status ON attendance(status)');

    // Leaves indexes
    await db.execute('CREATE INDEX IF NOT EXISTS idx_leaves_employee_id ON leaves(employee_id)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_leaves_start_date ON leaves(start_date)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_leaves_end_date ON leaves(end_date)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_leaves_status ON leaves(status)');

    // Payroll indexes
    await db.execute('CREATE INDEX IF NOT EXISTS idx_payroll_employee_id ON payroll(employee_id)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_payroll_pay_period_start ON payroll(pay_period_start)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_payroll_status ON payroll(status)');

    // Performance indexes
    await db.execute('CREATE INDEX IF NOT EXISTS idx_performance_employee_id ON performance(employee_id)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_performance_review_period ON performance(review_period)');
  }

  /// Create database views for common queries
  Future<void> _createViews(Database db) async {
    // Employee summary view
    await db.execute('''
      CREATE VIEW IF NOT EXISTS employee_summary AS
      SELECT 
        e.id,
        e.employee_id,
        e.first_name || ' ' || e.last_name as full_name,
        e.email,
        e.department,
        e.designation,
        e.joining_date,
        e.status,
        COUNT(a.id) as total_attendance,
        COUNT(CASE WHEN a.status = 'present' THEN 1 END) as present_days,
        COUNT(CASE WHEN l.status = 'approved' THEN 1 END) as approved_leaves
      FROM employees e
      LEFT JOIN attendance a ON e.id = a.employee_id
      LEFT JOIN leaves l ON e.id = l.employee_id
      GROUP BY e.id
    ''');

    // Attendance summary view
    await db.execute('''
      CREATE VIEW IF NOT EXISTS attendance_summary AS
      SELECT 
        e.id as employee_id,
        e.first_name || ' ' || e.last_name as employee_name,
        e.department,
        strftime('%Y-%m', a.date) as month,
        COUNT(CASE WHEN a.status = 'present' THEN 1 END) as present_days,
        COUNT(CASE WHEN a.status = 'absent' THEN 1 END) as absent_days,
        COUNT(CASE WHEN a.status = 'late' THEN 1 END) as late_days
      FROM employees e
      LEFT JOIN attendance a ON e.id = a.employee_id
      GROUP BY e.id, strftime('%Y-%m', a.date)
    ''');
  }

  /// Get database statistics
  Future<Map<String, dynamic>> getDatabaseStats() async {
    final db = await database;
    
    final employeeCount = (await db.rawQuery('SELECT COUNT(*) as count FROM employees')).first['count'] as int? ?? 0;
    final userCount = (await db.rawQuery('SELECT COUNT(*) as count FROM users')).first['count'] as int? ?? 0;
    final attendanceCount = (await db.rawQuery('SELECT COUNT(*) as count FROM attendance')).first['count'] as int? ?? 0;
    final leavesCount = (await db.rawQuery('SELECT COUNT(*) as count FROM leaves')).first['count'] as int? ?? 0;
    final payrollCount = (await db.rawQuery('SELECT COUNT(*) as count FROM payroll')).first['count'] as int? ?? 0;

    return {
      'employees': employeeCount,
      'users': userCount,
      'attendance_records': attendanceCount,
      'leave_records': leavesCount,
      'payroll_records': payrollCount,
    };
  }

  /// Optimize database by running VACUUM and ANALYZE
  Future<void> optimizeDatabase() async {
    final db = await database;
    await db.execute('VACUUM');
    await db.execute('ANALYZE');
  }

  /// Backup database (Native platforms only - skipped on Web as it's not supported via Virtual FS)
  Future<String?> backupDatabase() async {
    final db = await database;
    
    if (kIsWeb) {
       Logger.warning('Backup is not supported natively on Web platform. Skipping.');
       return null;
    }
    final dbPath = await getDatabasesPath();
    final backupPath = join(dbPath, 'hr360_backup_${DateTime.now().millisecondsSinceEpoch}.db');
    
    await db.execute('VACUUM INTO ?', [backupPath]);
    return backupPath;
  }

  /// Restore database from backup (Native platforms only)
  Future<void> restoreDatabase(String backupPath) async {
    if (kIsWeb) {
      Logger.error('Restore is not supported natively on Web platform.');
      return;
    }
    final dbPath = await getDatabasesPath();
    final currentPath = join(dbPath, _databaseName);
    
    await close();
    await deleteDatabase(currentPath);
    
    final backupFile = File(backupPath);
    await backupFile.copy(currentPath);
    
    _database = null;
  }

  /// Close database connection
  Future<void> close() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
  }
}
