import 'dart:io' show Platform;
import 'package:sqflite/sqflite.dart' as sqflite;
import 'package:path/path.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

// Conditional imports for desktop platforms
import 'package:sqflite_common_ffi/sqflite_ffi.dart'
    if (dart.library.io) 'package:sqflite_common_ffi/sqflite_ffi.dart';

// Platform detection getters
bool get isWindows => !kIsWeb && Platform.isWindows;
bool get isLinux => !kIsWeb && Platform.isLinux;
bool get isMacOS => !kIsWeb && Platform.isMacOS;

/// Centralized database initialization service
/// Ensures databaseFactory and database are initialized only once
class DatabaseInitializer {
  static final DatabaseInitializer _instance = DatabaseInitializer._internal();
  factory DatabaseInitializer() => _instance;
  DatabaseInitializer._internal();

  Database? _db;
  bool _isInitialized = false;

  /// Get the singleton database instance
  Database get db {
    if (_db == null) {
      throw Exception('Database not initialized. Call initialize() first.');
    }
    return _db!;
  }

  /// Check if database is initialized
  bool get isInitialized => _isInitialized;

  /// Initialize the database (singleton)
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
        options: sqflite.OpenDatabaseOptions(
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

  /// Database creation callback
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
        updatedAt TEXT,
        organizationId TEXT,
        organization_id TEXT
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
        updatedAt TEXT,
        organizationId TEXT,
        organization_id TEXT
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
        updatedAt TEXT,
        organizationId TEXT,
        organization_id TEXT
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
        updatedAt TEXT,
        organizationId TEXT,
        organization_id TEXT
      )
    ''');
  }

  /// Database upgrade callback
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Handle database upgrades here
    // This is a placeholder for future schema migrations
  }

  /// Close the database connection
  Future<void> close() async {
    if (_db != null) {
      await _db!.close();
      _db = null;
      _isInitialized = false;
    }
  }
}
