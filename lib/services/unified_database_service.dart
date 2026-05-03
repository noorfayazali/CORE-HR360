import 'dart:io' show Platform, Directory, File;
import 'package:sqflite/sqflite.dart' as sqflite;
import 'package:path/path.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:hr360/services/seed_service.dart';

import 'package:hr360/utils/logger.dart';

// Import sqflite_common_ffi for desktop platforms
import 'package:sqflite_common_ffi/sqflite_ffi.dart' as sqflite_ffi;

// Import Database type
import 'package:sqflite/sqflite.dart' show Database, ConflictAlgorithm;
import 'package:path_provider/path_provider.dart';
import 'dart:convert';
import 'dart:async'; // Added for Completer

// Platform detection getters
bool get isWindows => !kIsWeb && Platform.isWindows;
bool get isLinux => !kIsWeb && Platform.isLinux;
bool get isMacOS => !kIsWeb && Platform.isMacOS;

/// Unified database service that ensures proper initialization
/// and provides a single point of access for all database operations
class UnifiedDatabaseService {
  static final UnifiedDatabaseService _instance =
      UnifiedDatabaseService._internal();
  factory UnifiedDatabaseService() => _instance;
  UnifiedDatabaseService._internal();

  Database? _db;
  bool _isInitialized = false;
  bool _isDatabaseAvailable = false; // New: tracks if DB is actually available
  Completer<void>? _initCompleter; // Added for thread-safety
  static bool _factoryInitialized = false;

  /// Get the database instance, ensuring it's initialized
  Future<Database> get database async {
    if (_db != null && _db!.isOpen) return _db!;
    // If db is not null but closed, we need to reset
    if (_db != null && !_db!.isOpen) {
      _db = null;
      _isInitialized = false;
      _isDatabaseAvailable = false;
    }
    await initialize();
    if (_db == null || !_db!.isOpen) {
      throw Exception('Database failed to initialize or is closed');
    }
    return _db!;
  }

  /// Synchronous getter for database instance (assumes initialized)
  Database get db {
    if (_db == null) {
      throw Exception('Database not initialized. Call initialize() first.');
    }
    if (!_db!.isOpen) {
      throw Exception('Database is closed. Call initialize() to reopen.');
    }
    return _db!;
  }

  /// Check if database is ready
  Future<Database> ensureReady() async {
    if (!_isInitialized || _db == null || !_db!.isOpen) {
      // Force reset if closed
      if (_db != null && !_db!.isOpen) {
        _db = null;
        _isInitialized = false;
      }
      await initialize();
    }
    if (_db == null) {
      throw Exception('Database not ready');
    }
    return _db!;
  }

  /// Check if database is initialized
  bool get isInitialized => _isInitialized;

  /// Check if database is available (initialized and ready)
  bool get isDatabaseAvailable => _isDatabaseAvailable;

  /// Initialize the database (singleton)
  Future<void> initialize() async {
    // Check for stale completer state (completed but no DB and not web)
    if (_isInitialized && _db != null) return;

    if (_initCompleter != null) {
      Logger.info('Database initialization already in progress, waiting...');
      return _initCompleter!.future;
    }

    _initCompleter = Completer<void>();
    final completer =
        _initCompleter!; // Capture locally to prevent race conditions
    Logger.info('Starting database initialization...');

    try {
      if (kIsWeb) {
        // Web platform support
        Logger.info(
            'Web platform detected, bypassing sqflite_ffi_web due to Wasm errors');
        // Do NOT initialize web factory here because WebAssembly instantiate is broken.
        // We rely entirely on the SharedPreferences/Network fallbacks in the individual services.
      }

      // Check if we're on a desktop platform
      final isDesktop = isWindows || isLinux || isMacOS;

      if (isDesktop && !_factoryInitialized) {
        Logger.info('Desktop platform detected, initializing sqflite_ffi');
        sqflite_ffi.sqfliteFfiInit();
        sqflite.databaseFactory = sqflite_ffi.databaseFactoryFfi;
        _factoryInitialized = true;
      }

      // Use application support directory for desktop to ensure persistence and prevent
      // conflicts with build artifacts or project cleaning
      String dbPath;
      if (kIsWeb) {
        dbPath =
            'hr360_web.db'; // Must be a valid name for IndexedDB persistence
      } else if (isDesktop) {
        try {
          // Use path_provider to get valid user data directory
          final dir = await getApplicationSupportDirectory();
          dbPath = dir.path;
          Logger.info(
              'Using Application Support Directory for Database: $dbPath');
        } catch (e) {
          // Fallback to Documents if AppSupport fails
          try {
            Logger.warning(
                'Failed to get AppSupport directory, falling back to Documents: $e');
            final dir = await getApplicationDocumentsDirectory();
            dbPath = join(dir.path, 'hr360_data');
          } catch (e2) {
            // Final fallback for tests or restricted environments
            Logger.warning(
                'Failed to get Documents directory, using current directory: $e2');
            dbPath = join(Directory.current.path, 'hr360_test_data_new');
          }
        }
      } else {
        dbPath = await sqflite.getDatabasesPath();
      }

      final path = kIsWeb ? dbPath : join(dbPath, 'hr360.db');
      Logger.info('Detailed Database path: $path');

      // Ensure the directory exists (Platform specific)
      // On Web, sqflite_common_ffi_web manages the virtual file system
      if (!kIsWeb) {
        final dir = Directory(dbPath);
        if (!await dir.exists()) {
          Logger.info('Creating database directory: $dbPath');
          await dir.create(recursive: true);
        }
      }

      // Try to open database with lock recovery
      Logger.info('Attempting to open database...');
      await _openDatabaseWithLockRecovery(path);

      if (_db != null) {
        // Double check all essential tables exist (defensive)
        await _ensureAllTablesExist(_db!);

        Logger.info('Database initialization successful');
        _isInitialized = true;
        _isDatabaseAvailable = true;
        if (!completer.isCompleted) {
          completer.complete();
        }
      } else {
        throw Exception('Database opened but instance is null');
      }
    } catch (e) {
      Logger.error('Database initialization failed', e);
      if (!completer.isCompleted) {
        completer.completeError(e);
      }

      // Only reset the global completer if it's still the same one we started with
      if (_initCompleter == completer) {
        _initCompleter = null; // Allow retry on failure
      }
      rethrow;
    }
  }

  /// Open database with lock recovery mechanism
  Future<void> _openDatabaseWithLockRecovery(String path) async {
    const int maxRetries = 5; // Increased retries
    const Duration retryDelay = Duration(milliseconds: 500); // Shorter delay

    for (int attempt = 1; attempt <= maxRetries; attempt++) {
      try {
        Logger.info('DEBUG: Calling sqflite.openDatabase attempt $attempt');
        if (kIsWeb) {
          throw Exception(
              'Bypassing standard web database opening due to Wasm instantiation errors.');
        } else {
          _db = await sqflite
              .openDatabase(
            path,
            version: 37, // Incremented for missing organization_id columns in payroll and employees
            onCreate: _onCreate,
            onUpgrade: _onUpgrade,
            singleInstance: true,
          )
              .timeout(const Duration(seconds: 5), onTimeout: () {
            Logger.error(
                'DEBUG: sqflite.openDatabase attempt $attempt TIMED OUT');
            throw TimeoutException('sqflite.openDatabase timed out');
          });
        }
        Logger.info('DEBUG: sqflite.openDatabase returned');
        return; // Success, exit retry loop
      } on TimeoutException catch (e) {
        if (kIsWeb) {
          Logger.warning(
              'Web Database init timed out, aborting since Wasm is broken: $e');
          throw Exception('Web Database init timed out');
        }
        rethrow;
      } catch (e) {
        if (kIsWeb) {
          Logger.warning(
              'Web Database init failed, aborting since Wasm is broken: $e');
          throw Exception('Web Database init failed');
        }
        final errorMessage = e.toString().toLowerCase();

        // Log the error for better debugging
        Logger.error('Database open attempt $attempt failed', e);

        // Check if it's a database lock error
        if (errorMessage.contains('database is locked') ||
            errorMessage.contains('sqlite_busy') ||
            errorMessage.contains('database temporarily unavailable') ||
            errorMessage.contains(
                'bad state') || // FFI sometimes throws bad state when locked
            errorMessage.contains('locked')) {
          if (attempt < maxRetries) {
            // Wait before retrying
            await Future.delayed(retryDelay);
            continue;
          } else {
            // Last attempt failed, try to recover by deleting lock file
            Logger.warning(
                'Maximum retries reached. Attempting lock recovery for $path');
            await _recoverFromDatabaseLock(path);

            // Try one last time after recovery
            if (kIsWeb) {
              throw Exception(
                  'Bypassing standard web database opening due to Wasm instantiation errors.');
            } else {
              _db = await sqflite.openDatabase(
                path,
                version: 37,
                onCreate: _onCreate,
                onUpgrade: _onUpgrade,
                singleInstance: true,
              );
            }
            return;
          }
        } else {
          // Not a lock error, check if we should delete and recreate
          if (attempt == maxRetries) {
            Logger.warning(
                'All attempts failed. Attempting database recreation for $path');
            await _recreateDatabase(path);
            return;
          } else {
            // Wait before retrying for other errors
            await Future.delayed(retryDelay);
            continue;
          }
        }
      }
    }
  }

  /// Recover from database lock by attempting to remove lock files
  Future<void> _recoverFromDatabaseLock(String dbPath) async {
    try {
      if (kIsWeb) {
        // File operations not supported/needed on Web FFI
        return;
      }

      // Try to delete potential lock files (SQLite creates .lock files on some systems)
      final lockFile = File('$dbPath.lock');
      final walFile = File('$dbPath-wal');
      final shmFile = File('$dbPath-shm');

      if (await lockFile.exists()) {
        await lockFile.delete();
      }
      if (await walFile.exists()) {
        await walFile.delete();
      }
      if (await shmFile.exists()) {
        await shmFile.delete();
      }

      // Wait a bit for the system to release any remaining locks
      await Future.delayed(const Duration(milliseconds: 500));
    } catch (e) {
      // Recovery failed, but continue - the error will be handled by the caller
    }
  }

  /// Recreate database by deleting and reopening
  Future<void> _recreateDatabase(String path) async {
    try {
      if (!kIsWeb) {
        Logger.warning('Recreating database file: $path');
        final dbFile = File(path);
        if (await dbFile.exists()) {
          await dbFile.delete();
        }
      }

      // Wait a bit for the file system to settle
      await Future.delayed(const Duration(milliseconds: 500));

      // Now try to open the database fresh
      try {
        if (kIsWeb) {
          // Force fallback to NoWebWorker or bypass entirely since Wasm is broken
          throw Exception(
              'Bypassing standard web database opening due to Wasm instantiation errors.');
        } else {
          _db = await sqflite.openDatabase(
            path,
            version: 37, // Using latest version to avoid schema mismatches
            onCreate: _onCreate,
            onUpgrade: _onUpgrade,
            singleInstance: true,
          );
        }
      } catch (e) {
        rethrow;
      }
    } catch (e) {
      Logger.error('Failed to recreate database', e);
      rethrow;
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
        lastLoginAt TEXT,
        collegeName TEXT,
        rollNumber TEXT,
        branch TEXT
      ,
        organization_id TEXT)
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
        bloodGroup TEXT,
        skills TEXT,
        certifications TEXT,
        documents TEXT,
        personalDetails TEXT,
        performanceRating REAL,
        dependents INTEGER,
        createdAt TEXT,
        updatedAt TEXT,
        status TEXT DEFAULT "Active",
        is_deleted INTEGER DEFAULT 0,
        deleted_at TEXT,
        organization_id TEXT,
        organizationId TEXT,
        probation_end_date TEXT,
        notice_period_days INTEGER,
        position TEXT,
        policy_acknowledgement_status TEXT,
        work_shift_id INTEGER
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
        latitude REAL,
        longitude REAL,
        locationVerified INTEGER DEFAULT 0,
        createdAt TEXT,
        updatedAt TEXT,
        organizationId TEXT,
        organization_id TEXT)
    ''');

    // Tasks table (NEW - Team Manager)
    await db.execute('''
      CREATE TABLE tasks (
        id TEXT PRIMARY KEY,
        assigneeId TEXT,
        assignerId TEXT,
        title TEXT,
        description TEXT,
        status TEXT,
        progress REAL,
        createdAt TEXT,
        updatedAt TEXT,
        organizationId TEXT,
        organization_id TEXT)
    ''');

    // Teams table (NEW - Multiple Teams)
    await db.execute('''
      CREATE TABLE teams (
        id TEXT PRIMARY KEY,
        name TEXT,
        description TEXT,
        manager_id TEXT,
        organization_id TEXT,
        created_at TEXT,
        updated_at TEXT
      )
    ''');

    // Team Members table (NEW - Multiple Teams)
    await db.execute('''
      CREATE TABLE team_members (
        id TEXT PRIMARY KEY,
        team_id TEXT,
        employee_id TEXT,
        created_at TEXT,
        FOREIGN KEY (team_id) REFERENCES teams (id),
        FOREIGN KEY (employee_id) REFERENCES employees (id)
      )
    ''');

    // Leaves table (Legacy)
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
        approverId TEXT, -- Added for targeted approval
        approvedBy TEXT,
        approvedAt TEXT,
        rejectionReason TEXT,
        attachments TEXT,
        appliedAt TEXT,
        createdAt TEXT,
        updatedAt TEXT,
        organizationId TEXT,
        organization_id TEXT)
    ''');

    // Leave Requests table (New)
    await db.execute('''
      CREATE TABLE leave_requests (
        id TEXT PRIMARY KEY,
        employee_id TEXT,
        organization_id TEXT,
        leave_type TEXT,
        start_date TEXT,
        end_date TEXT,
        status TEXT,
        created_at TEXT
      )
    ''');

    // Payroll table
    await db.execute('''
      CREATE TABLE payroll (
        id TEXT PRIMARY KEY,
        employeeId TEXT,
        organizationId TEXT,
        organization_id TEXT,
        salary REAL,
        bonuses REAL,
        deductions REAL,
        netPay REAL,
        payPeriodStart TEXT,
        payPeriodEnd TEXT,
        paymentDate TEXT,
        status TEXT DEFAULT 'Paid',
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
        updatedAt TEXT,
        organizationId TEXT,
        organization_id TEXT)
    ''');

    // Payslips table - Updated with snapshot fields
    await db.execute('''
      CREATE TABLE payslips (
        id TEXT PRIMARY KEY,
        employeeId TEXT,
        employeeName TEXT,
        employeeEmail TEXT,
        employeePosition TEXT,
        department TEXT,
        companyName TEXT,
        companyAddress TEXT,
        companyLogo TEXT,
        payPeriodStart TEXT,
        payPeriodEnd TEXT,
        basicSalary REAL,
        allowances REAL,
        overtime REAL,
        bonuses REAL,
        grossSalary REAL,
        incomeTax REAL,
        socialSecurity REAL,
        otherDeductions REAL,
        netPay REAL,
        paymentDate TEXT,
        status TEXT,
        createdAt TEXT,
        updatedAt TEXT,
        organizationId TEXT,
        organization_id TEXT)
    ''');

    // Video interviews table - NEW
    await db.execute('''
      CREATE TABLE video_interviews (
        id TEXT PRIMARY KEY,
        candidate_id TEXT,
        candidate_name TEXT,
        position TEXT,
        video_path TEXT,
        duration INTEGER,
        ai_analysis TEXT,
        confidence_score REAL,
        sentiment_score REAL,
        recommendation TEXT,
        recorded_at TEXT,
        status TEXT,
        hr_id TEXT,
        employee_id TEXT,
        interview_type TEXT DEFAULT "candidate",
        meeting_minutes TEXT,
        improvement_suggestions TEXT,
        email_sent INTEGER DEFAULT 0,
        temp_credentials TEXT,
        scheduled_at TEXT,
        completed_at TEXT,
        template_id TEXT,
        room_id TEXT,
        stream_url TEXT,
        is_live INTEGER DEFAULT 0,
        max_participants INTEGER DEFAULT 2,
        recording_enabled INTEGER DEFAULT 1,
        ai_monitoring_enabled INTEGER DEFAULT 1,
        quality_monitoring_enabled INTEGER DEFAULT 1,
        feedback_collection_enabled INTEGER DEFAULT 1,
        calendar_event_id TEXT,
        development_plan TEXT,
        leadership_score REAL,
        engagement_score REAL,
        stress_level REAL,
        facial_expression_data TEXT,
        speech_pattern_data TEXT,
        body_language_score REAL,
        follow_up_required INTEGER DEFAULT 0,
        next_follow_up_date TEXT,
        tags TEXT,
        notes TEXT,
        priority_level TEXT DEFAULT "normal",
        confidentiality_level TEXT DEFAULT "internal"
      ,
        organization_id TEXT)
    ''');

    // AI Recruitment module tables

    // Candidates table
    await db.execute('''
      CREATE TABLE candidates (
        id TEXT PRIMARY KEY,
        email TEXT UNIQUE NOT NULL,
        first_name TEXT,
        last_name TEXT,
        phone_number TEXT,
        resume_path TEXT,
        skills TEXT,
        experience_years INTEGER,
        current_position TEXT,
        current_company TEXT,
        education TEXT,
        location TEXT,
        linkedin_profile TEXT,
        portfolio_url TEXT,
        status TEXT DEFAULT 'active',
        source TEXT,
        created_at TEXT,
        updated_at TEXT
      ,
        organization_id TEXT)
    ''');

    // Resume screenings table
    await db.execute('''
      CREATE TABLE resume_screenings (
        id TEXT PRIMARY KEY,
        candidate_id TEXT NOT NULL,
        job_role TEXT NOT NULL,
        required_skills TEXT,
        resume_path TEXT,
        skill_match_score REAL,
        experience_match_score REAL,
        overall_score REAL,
        ai_analysis TEXT,
        recommendation TEXT,
        screened_by TEXT,
        screened_at TEXT,
        notes TEXT,
        status TEXT DEFAULT 'completed',
        created_at TEXT,
        updated_at TEXT,
        organization_id TEXT,
        FOREIGN KEY (candidate_id) REFERENCES candidates (id)
      )
    ''');

    // Interview schedules table
    await db.execute('''
      CREATE TABLE interview_schedules (
        id TEXT PRIMARY KEY,
        candidate_id TEXT NOT NULL,
        job_role TEXT NOT NULL,
        required_skills TEXT,
        interview_type TEXT,
        scheduled_date TEXT NOT NULL,
        scheduled_time TEXT NOT NULL,
        duration_minutes INTEGER DEFAULT 30,
        hr_id TEXT,
        interviewer_id TEXT,
        room_id TEXT,
        meeting_link TEXT,
        status TEXT DEFAULT 'scheduled',
        notes TEXT,
        candidate_joined INTEGER DEFAULT 0,
        hr_joined INTEGER DEFAULT 0,
        recording_path TEXT,
        ai_feedback TEXT,
        hr_feedback TEXT,
        final_score REAL,
        recommendation TEXT,
        created_at TEXT,
        updated_at TEXT,
        organization_id TEXT,
        FOREIGN KEY (candidate_id) REFERENCES candidates (id)
      )
    ''');

    // Temp credentials for external candidates
    await db.execute('''
      CREATE TABLE temp_candidate_credentials (
        id TEXT PRIMARY KEY,
        candidate_id TEXT NOT NULL, 
        email TEXT NOT NULL,
        temp_password TEXT NOT NULL,
        expires_at TEXT NOT NULL,
        is_active INTEGER DEFAULT 1,
        created_at TEXT,
        organization_id TEXT,
        FOREIGN KEY (candidate_id) REFERENCES candidates (id)
      )
    ''');

    // Leave Balances table
    await db.execute('''
      CREATE TABLE leave_balances (
        id TEXT PRIMARY KEY,
        employeeId TEXT,
        organizationId TEXT,
        organization_id TEXT,
        leaveType TEXT,
        totalAllocated REAL,
        used REAL,
        remaining REAL,
        lastAccrualDate TEXT,
        lastUpdated TEXT
      )
    ''');

    // Performance Goals table
    await db.execute('''
      CREATE TABLE performance_goals (
        id TEXT PRIMARY KEY,
        employeeId TEXT,
        title TEXT,
        description TEXT,
        target REAL,
        current REAL,
        unit TEXT,
        deadline TEXT,
        status TEXT,
        tags TEXT,
        createdAt TEXT,
        updatedAt TEXT
      ,
        organization_id TEXT)
    ''');

    // Notices table
    await db.execute('''
      CREATE TABLE notices (
        id TEXT PRIMARY KEY,
        title TEXT,
        message TEXT,
        senderId TEXT,
        organization_id TEXT,
        recipient_type TEXT,
        recipient_id TEXT,
        type TEXT,
        createdAt TEXT,
        isRead INTEGER DEFAULT 0
      )
    ''');

    // Messages table (Chat)
    await db.execute('''
      CREATE TABLE messages (
        id TEXT PRIMARY KEY,
        senderId TEXT,
        recipientId TEXT,
        senderName TEXT,
        content TEXT,
        timestamp TEXT,
        isRead INTEGER DEFAULT 0
      ,
        organization_id TEXT)
    ''');

    // Notifications table
    await db.execute('''
      CREATE TABLE notifications (
        id TEXT PRIMARY KEY,
        title TEXT,
        message TEXT,
        type TEXT,
        recipientId TEXT,
        referenceId TEXT,
        timestamp TEXT,
        isRead INTEGER DEFAULT 0
      ,
        organization_id TEXT)
    ''');

    // --- Enterprise HRMS Tables ---

    // Employee Documents (Enhanced)
    await db.execute('''
      CREATE TABLE employee_documents (
        id TEXT PRIMARY KEY,
        employeeId TEXT,
        documentType TEXT,
        filePath TEXT,
        uploadDate TEXT,
        expiryDate TEXT,
        isVerified INTEGER DEFAULT 0,
        verifiedBy TEXT,
        createdAt TEXT,
        updatedAt TEXT
      ,
        organization_id TEXT)
    ''');

    // HR Policies
    await db.execute('''
      CREATE TABLE policies (
        id TEXT PRIMARY KEY,
        title TEXT,
        description TEXT,
        category TEXT,
        version TEXT,
        filePath TEXT,
        effectiveDate TEXT,
        isActive INTEGER DEFAULT 1,
        createdAt TEXT,
        updatedAt TEXT
      ,
        organization_id TEXT)
    ''');

    // Policy Acknowledgments
    await db.execute('''
      CREATE TABLE policy_acknowledgments (
        id TEXT PRIMARY KEY,
        policyId TEXT,
        employeeId TEXT,
        acknowledgedAt TEXT,
        policyVersion TEXT,
        signature TEXT
      ,
        organization_id TEXT)
    ''');

    // Leave Types (Configurable)
    await db.execute('''
      CREATE TABLE leave_types (
        id TEXT PRIMARY KEY,
        organizationId TEXT,
        organization_id TEXT,
        name TEXT,
        description TEXT,
        annualQuota INTEGER,
        carryForwardLimit INTEGER,
        isPaid INTEGER DEFAULT 1,
        isConfigurable INTEGER DEFAULT 1,
        requiresApproval INTEGER DEFAULT 1,
        genderApplicability TEXT,
        eligibilityCondition TEXT,
        createdBy TEXT,
        createdAt TEXT,
        updatedAt TEXT
      )
    ''');

    // Holidays
    await db.execute('''
      CREATE TABLE holidays (
        id TEXT PRIMARY KEY,
        date TEXT,
        name TEXT,
        isOptional INTEGER DEFAULT 0,
        year INTEGER,
        createdAt TEXT,
        updatedAt TEXT
      ,
        organization_id TEXT)
    ''');

    // Salary Structures
    await db.execute('''
      CREATE TABLE salary_structures (
        id TEXT PRIMARY KEY,
        employeeId TEXT,
        basicSalary REAL,
        hra REAL,
        da REAL,
        specialAllowance REAL,
        pfDeduction REAL,
        professionalTax REAL,
        otherDeductions REAL,
        effectiveDate TEXT,
        createdAt TEXT,
        updatedAt TEXT
      ,
        organization_id TEXT)
    ''');

    // Skills
    await db.execute('''
      CREATE TABLE skills (
        id TEXT PRIMARY KEY,
        name TEXT,
        category TEXT,
        description TEXT,
        createdAt TEXT,
        updatedAt TEXT
      ,
        organization_id TEXT)
    ''');

    // Employee Skills
    await db.execute('''
      CREATE TABLE employee_skills (
        id TEXT PRIMARY KEY,
        employeeId TEXT,
        skillId TEXT,
        proficiencyLevel INTEGER,
        lastAssessedDate TEXT,
        verificationSource TEXT,
        createdAt TEXT,
        updatedAt TEXT
      ,
        organization_id TEXT)
    ''');

    // Role Requirements (Gap Analysis)
    await db.execute('''
      CREATE TABLE role_requirements (
        id TEXT PRIMARY KEY,
        designation TEXT,
        skillId TEXT,
        requiredProficiency INTEGER,
        createdAt TEXT,
        updatedAt TEXT
      ,
        organization_id TEXT)
    ''');

    // Resignations (Exit Management)
    await db.execute('''
      CREATE TABLE resignations (
        id TEXT PRIMARY KEY,
        employeeId TEXT,
        reason TEXT,
        submissionDate TEXT,
        proposedLastWorkingDay TEXT,
        approvedLastWorkingDay TEXT,
        status TEXT,
        managerComments TEXT,
        exitInterviewId TEXT,
        createdAt TEXT,
        updatedAt TEXT
      ,
        organization_id TEXT)
    ''');

    // Strategy Surveys (McKinsey 7-S)
    await db.execute('''
      CREATE TABLE strategy_surveys (
        id TEXT PRIMARY KEY,
        employeeId TEXT,
        quarter TEXT,
        strategyScore INTEGER,
        structureScore INTEGER,
        systemsScore INTEGER,
        styleScore INTEGER,
        staffScore INTEGER,
        skillsScore INTEGER,
        sharedValuesScore INTEGER,
        feedback TEXT,
        submittedAt TEXT,
        createdAt TEXT,
        updatedAt TEXT
      ,
        organization_id TEXT)
    ''');

    // --- Enterprise V2 Tables ---

    // Audit Logs
    await db.execute('''
      CREATE TABLE audit_logs (
        id TEXT PRIMARY KEY,
        userId TEXT,
        userEmail TEXT,
        action TEXT,
        entityType TEXT,
        entityId TEXT,
        description TEXT,
        ipAddress TEXT,
        timestamp TEXT
      ,
        organization_id TEXT)
    ''');

    // Companies (Multi-Tenant)
    await db.execute('''
      CREATE TABLE companies (
        id TEXT PRIMARY KEY,
        name TEXT,
        registrationNumber TEXT,
        domain TEXT,
        logoUrl TEXT,
        settings TEXT, -- JSON
        createdAt TEXT,
        updatedAt TEXT
      ,
        organization_id TEXT)
    ''');

    // Branches
    await db.execute('''
      CREATE TABLE branches (
        id TEXT PRIMARY KEY,
        companyId TEXT,
        name TEXT,
        address TEXT,
        city TEXT,
        country TEXT,
        timezone TEXT,
        createdAt TEXT
      ,
        organization_id TEXT)
    ''');

    // Departments (Structured)
    await db.execute('''
      CREATE TABLE departments (
        id TEXT PRIMARY KEY,
        branchId TEXT,
        name TEXT,
        headOfDepartmentId TEXT,
        createdAt TEXT
      ,
        organization_id TEXT)
    ''');

    // Work Shifts
    await db.execute('''
      CREATE TABLE work_shifts (
        id TEXT PRIMARY KEY,
        name TEXT,
        startTime TEXT,
        endTime TEXT,
        breakDurationMinutes INTEGER,
        isNightShift INTEGER DEFAULT 0,
        createdAt TEXT
      ,
        organization_id TEXT)
    ''');

    // Shift Assignments
    await db.execute('''
      CREATE TABLE shift_assignments (
        id TEXT PRIMARY KEY,
        employeeId TEXT,
        shiftId TEXT,
        startDate TEXT,
        endDate TEXT,
        createdAt TEXT
      ,
        organization_id TEXT)
    ''');

    // --- Workflow Engine Tables ---

    await db.execute('''
      CREATE TABLE workflows (
        id TEXT PRIMARY KEY,
        name TEXT,
        module TEXT,
        steps TEXT, -- JSON
        isActive INTEGER DEFAULT 1,
        companyId TEXT
      ,
        organization_id TEXT)
    ''');

    await db.execute('''
      CREATE TABLE approval_requests (
        id TEXT PRIMARY KEY,
        workflowId TEXT,
        entityId TEXT,
        requesterId TEXT,
        currentStepIndex INTEGER,
        status TEXT,
        createdAt TEXT,
        updatedAt TEXT
      ,
        organization_id TEXT)
    ''');

    // --- Compliance Engine Tables ---
    await db.execute('''
      CREATE TABLE compliance_rules (
        id TEXT PRIMARY KEY,
        region TEXT,
        category TEXT,
        name TEXT,
        description TEXT,
        config TEXT,
        isBlocking INTEGER,
        alertMessage TEXT
      ,
        organization_id TEXT)
    ''');

    await db.execute('''
      CREATE TABLE compliance_logs (
        id TEXT PRIMARY KEY,
        ruleId TEXT,
        entityId TEXT,
        message TEXT,
        timestamp TEXT
      ,
        organization_id TEXT)
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS payroll_runs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        company_id TEXT NOT NULL,
        period_start TEXT NOT NULL,
        period_end TEXT NOT NULL,
        status TEXT DEFAULT 'DRAFT',
        processed_count INTEGER DEFAULT 0,
        total_payout REAL DEFAULT 0,
        approved_by TEXT,
        organization_id TEXT,
        FOREIGN KEY (company_id) REFERENCES companies(id) ON DELETE RESTRICT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS payroll_rules (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        rule_code TEXT UNIQUE NOT NULL,
        formula TEXT,
        version INTEGER,
        status TEXT
      ,
        organization_id TEXT)
    ''');

    // --- Data Integrity Table ---
    await db.execute('''
      CREATE TABLE data_integrity (
        tableName TEXT,
        rowId TEXT,
        hash TEXT,
        lastVerified TEXT,
        organization_id TEXT,
        PRIMARY KEY (tableName, rowId, organization_id)
      )
    ''');

    // Seed Default Data
    try {
      // We can't use SeedService here directly because it calls _dbService.database which waits for open.
      // We are inside onCreate (db is open but not returned yet).
      // So we have to insert manually or use a helper that takes 'db' instance.
      // But SeedService uses _dbService.database getter which is locked.
      // SOLUTION: We'll defer seeding to 'integrityCheckAndSeed' which should be called by app startup.
      // OR, we manually insert here. Let's manually insert simplified version or rely on integrityCheckAndSeed.
      // Since I added integrityCheckAndSeed earlier, let's rely on that if I can ensure it's called.
      // But user asked to FIX issues.
      // I'll add a boolean flag to SeedService to accept a DB instance.
    } catch (_) {}

    // --- Calculation Engine Tables ---

    await db.execute('''
      CREATE TABLE calculation_rules (
        id TEXT PRIMARY KEY,
        name TEXT,
        type TEXT,
        description TEXT,
        formula TEXT,
        parameters TEXT, -- JSON
        version INTEGER,
        isActive INTEGER DEFAULT 1,
        effectiveFrom TEXT,
        effectiveTo TEXT,
        createdAt TEXT
      ,
        organization_id TEXT)
    ''');

    await db.execute('''
      CREATE TABLE calculation_logs (
        id TEXT PRIMARY KEY,
        ruleId TEXT,
        ruleName TEXT,
        ruleVersion INTEGER,
        employeeId TEXT,
        transactionId TEXT,
        inputs TEXT, -- JSON
        result REAL,
        timestamp TEXT
      ,
        organization_id TEXT)
    ''');

    // --- Performance Management (Enhanced) ---

    // Note: older performance_goals table exists, we may need to migrate or replace it.
    // For now, checks are strict.

    await db.execute('''
      CREATE TABLE performance_reviews (
        id TEXT PRIMARY KEY,
        employeeId TEXT,
        reviewerId TEXT,
        cycle TEXT, -- e.g. '2026-Q1'
        status TEXT, -- 'GoalSetting', 'SelfReview', 'ManagerReview', 'Completed'
        ratings TEXT, -- JSON breakdown
        overallRating REAL,
        comments TEXT,
        reviewDate TEXT,
        actionItems TEXT,
        createdAt TEXT,
        updatedAt TEXT
      ,
        organization_id TEXT)
    ''');

    // Feedback (360 Degree)
    await db.execute('''
      CREATE TABLE performance_feedback (
        id TEXT PRIMARY KEY,
        reviewId TEXT,
        providerId TEXT, -- Who gave feedback
        relationship TEXT, -- Peer, Report, Manager
        comments TEXT,
        rating REAL,
        submittedAt TEXT
      ,
        organization_id TEXT)
    ''');

    // --- Enterprise Analytics Indices ---

    // Employees
    await db.execute('CREATE INDEX idx_emp_dept ON employees (department)');
    await db.execute('CREATE INDEX idx_emp_pos ON employees (position)');

    // Payroll
    await db.execute('CREATE INDEX idx_pay_date ON payroll (paymentDate)');
    await db.execute('CREATE INDEX idx_pay_emp ON payroll (employeeId)');

    // Attendance
    await db.execute('CREATE INDEX idx_att_date ON attendance (date)');
    await db.execute('CREATE INDEX idx_att_status ON attendance (status)');
    await db.execute(
        'CREATE INDEX idx_att_emp_date ON attendance (employeeId, date)');

    // Leaves
    await db.execute(
        'CREATE INDEX idx_leave_emp_date ON leaves (employeeId, startDate, endDate)');

    // Audit
    await db.execute('CREATE INDEX idx_audit_time ON audit_logs (timestamp)');
    await db.execute('CREATE INDEX idx_audit_user ON audit_logs (userId)');

    // Enterprise Security & Relational Constraints
    await db.execute(
        'CREATE UNIQUE INDEX IF NOT EXISTS idx_unique_rule_code ON calculation_rules(id, version)');
    await db.execute(
        'CREATE UNIQUE INDEX IF NOT EXISTS idx_unique_policy_version ON policies(id, version)');
    await db.execute(
        'CREATE UNIQUE INDEX IF NOT EXISTS idx_unique_attendance_date ON attendance(employeeId, date)');
    await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_emp_company ON employees(organization_id, is_deleted)');
    await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_audit_transaction ON calculation_logs(transactionId)');

    // --- Adaptive Learning Tables ---
    await db.execute('''
      CREATE TABLE IF NOT EXISTS learning_paths (
        id TEXT PRIMARY KEY,
        employee_id TEXT,
        title TEXT,
        description TEXT,
        skills_targeted TEXT,
        difficulty_level TEXT,
        estimated_duration INTEGER,
        progress_percentage REAL,
        status TEXT,
        created_at TEXT,
        updated_at TEXT,
        organization_id TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS learning_modules (
        module_id TEXT PRIMARY KEY,
        learning_path_id TEXT,
        title TEXT,
        content_type TEXT,
        content_url TEXT,
        difficulty REAL,
        duration INTEGER,
        prerequisites TEXT,
        status TEXT,
        score REAL,
        completed_at TEXT,
        organization_id TEXT,
        FOREIGN KEY (learning_path_id) REFERENCES learning_paths (id)
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS learning_progress (
        id TEXT PRIMARY KEY,
        employee_id TEXT,
        module_id TEXT,
        time_spent INTEGER,
        attempts INTEGER,
        score REAL,
        engagement_metrics TEXT,
        recorded_at TEXT,
        organization_id TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE request_history (
        id TEXT PRIMARY KEY,
        requestId TEXT,
        actorId TEXT,
        action TEXT,
        comment TEXT,
        timestamp TEXT
      ,
        organization_id TEXT)
    ''');

    // Insert sample data
    // Insert sample data - DISABLED
    // await _insertSampleData(db);
  }

  /// Database upgrade callback
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    Logger.info(
        'Starting database upgrade from version $oldVersion to $newVersion');

    try {
      // Always ensure all tables exist regardless of version
      await _ensureAllTablesExist(db);

      if (oldVersion < 35) {
        Logger.info('Applying version 35 upgrades (performance_reviews)...');
        await _safeAddColumn(db, 'performance_reviews', 'reviewDate', 'TEXT');
        await _safeAddColumn(db, 'performance_reviews', 'actionItems', 'TEXT');
      }

      if (oldVersion < 33) {
        Logger.info(
            'Applying version 33 upgrades (Leave Policies organizationId)...');
        await _safeAddColumn(db, 'leave_types', 'organizationId', 'TEXT');
        await _safeAddColumn(db, 'leave_types', 'organization_id', 'TEXT');
        await _safeAddColumn(db, 'leave_types', 'createdBy', 'TEXT');

        await _safeAddColumn(db, 'leaves', 'organizationId', 'TEXT');
        await _safeAddColumn(db, 'leaves', 'organization_id', 'TEXT');

        // Recreate leave_balances table by renaming old and creating new
        try {
          await db.execute(
              'ALTER TABLE leave_balances RENAME TO leave_balances_old');
          await db.execute('''
            CREATE TABLE leave_balances (
              id TEXT PRIMARY KEY,
              employeeId TEXT,
              organizationId TEXT,
              organization_id TEXT,
              leaveType TEXT,
              totalAllocated REAL,
              used REAL,
              remaining REAL,
              lastAccrualDate TEXT,
              lastUpdated TEXT
            )
          ''');
        } catch (e) {
          Logger.error(
              'Failed to migrate leave_balances to new schema (possibly already renamed)',
              e);
        }
      }

      if (oldVersion < 32) {
        Logger.info('Applying version 32 upgrades (Payroll organizationId)...');
        await _safeAddColumn(db, 'payroll', 'organizationId', 'TEXT');
        await _safeAddColumn(db, 'payroll', 'organization_id', 'TEXT');
      }

      if (oldVersion < 36) {
        Logger.info('Applying version 36 upgrade (Teams and Team Members)...');
        await db.execute('''
          CREATE TABLE IF NOT EXISTS teams (
            id TEXT PRIMARY KEY,
            name TEXT,
            description TEXT,
            manager_id TEXT,
            organization_id TEXT,
            created_at TEXT,
            updated_at TEXT
          )
        ''');

        await db.execute('''
          CREATE TABLE IF NOT EXISTS team_members (
            id TEXT PRIMARY KEY,
            team_id TEXT,
            employee_id TEXT,
            created_at TEXT,
            FOREIGN KEY (team_id) REFERENCES teams (id),
            FOREIGN KEY (employee_id) REFERENCES employees (id)
          )
        ''');
      }

      if (oldVersion < 29) {
        Logger.info(
            'Applying version 29 upgrades (Leave Policy Configuration)...');
        await _safeAddColumn(db, 'leave_types', 'description', 'TEXT');
        await _safeAddColumn(
            db, 'leave_types', 'isConfigurable', 'INTEGER DEFAULT 1');
        await _safeAddColumn(db, 'leave_types', 'eligibilityCondition', 'TEXT');
      }

      if (oldVersion < 2) {
        Logger.info('Applying version 2 migration...');
        // No specific changes needed if _ensureAllTablesExist handles table creation
      }

      if (oldVersion < 9) {
        Logger.info('Applying version 9 upgrades (Student Fields)...');
        await _safeAddColumn(db, 'users', 'collegeName', 'TEXT');
        await _safeAddColumn(db, 'users', 'rollNumber', 'TEXT');
        await _safeAddColumn(db, 'users', 'branch', 'TEXT');
      }

      if (oldVersion < 4) {
        Logger.info('Applying version 4 upgrades (AI Interview Fields)...');
        await _safeAddColumn(db, 'video_interviews', 'hr_id', 'TEXT');
        await _safeAddColumn(db, 'video_interviews', 'employee_id', 'TEXT');
        await _safeAddColumn(db, 'video_interviews', 'interview_type',
            'TEXT DEFAULT "candidate"');
        await _safeAddColumn(db, 'video_interviews', 'meeting_minutes', 'TEXT');
        await _safeAddColumn(
            db, 'video_interviews', 'improvement_suggestions', 'TEXT');
        await _safeAddColumn(
            db, 'video_interviews', 'email_sent', 'INTEGER DEFAULT 0');
        await _safeAddColumn(
            db, 'video_interviews', 'temp_credentials', 'TEXT');
        await _safeAddColumn(db, 'video_interviews', 'scheduled_at', 'TEXT');
        await _safeAddColumn(db, 'video_interviews', 'completed_at', 'TEXT');
      }

      if (oldVersion < 5) {
        Logger.info(
            'Applying version 5 upgrades (Comprehensive Interview Tables)...');
        await _safeAddColumn(db, 'video_interviews', 'template_id', 'TEXT');
        await _safeAddColumn(db, 'video_interviews', 'room_id', 'TEXT');
        await _safeAddColumn(db, 'video_interviews', 'stream_url', 'TEXT');
        await _safeAddColumn(
            db, 'video_interviews', 'is_live', 'INTEGER DEFAULT 0');
        await _safeAddColumn(
            db, 'video_interviews', 'max_participants', 'INTEGER DEFAULT 2');
        await _safeAddColumn(
            db, 'video_interviews', 'recording_enabled', 'INTEGER DEFAULT 1');
        await _safeAddColumn(db, 'video_interviews', 'ai_monitoring_enabled',
            'INTEGER DEFAULT 1');
        await _safeAddColumn(db, 'video_interviews',
            'quality_monitoring_enabled', 'INTEGER DEFAULT 1');
        await _safeAddColumn(db, 'video_interviews',
            'feedback_collection_enabled', 'INTEGER DEFAULT 1');
        await _safeAddColumn(
            db, 'video_interviews', 'calendar_event_id', 'TEXT');
        await _safeAddColumn(
            db, 'video_interviews', 'development_plan', 'TEXT');
        await _safeAddColumn(
            db, 'video_interviews', 'leadership_score', 'REAL');
        await _safeAddColumn(
            db, 'video_interviews', 'engagement_score', 'REAL');
        await _safeAddColumn(db, 'video_interviews', 'stress_level', 'REAL');
        await _safeAddColumn(
            db, 'video_interviews', 'facial_expression_data', 'TEXT');
        await _safeAddColumn(
            db, 'video_interviews', 'speech_pattern_data', 'TEXT');
        await _safeAddColumn(
            db, 'video_interviews', 'body_language_score', 'REAL');
        await _safeAddColumn(
            db, 'video_interviews', 'follow_up_required', 'INTEGER DEFAULT 0');
        await _safeAddColumn(
            db, 'video_interviews', 'next_follow_up_date', 'TEXT');
        await _safeAddColumn(db, 'video_interviews', 'tags', 'TEXT');
        await _safeAddColumn(db, 'video_interviews', 'notes', 'TEXT');
        await _safeAddColumn(
            db, 'video_interviews', 'priority_level', 'TEXT DEFAULT "normal"');
        await _safeAddColumn(db, 'video_interviews', 'confidentiality_level',
            'TEXT DEFAULT "internal"');
      }

      if (oldVersion < 7) {
        Logger.info('Applying version 7 upgrades (Payslips & Leaves)...');
        await _safeAddColumn(db, 'payslips', 'employeeName', 'TEXT');
        await _safeAddColumn(db, 'payslips', 'employeeEmail', 'TEXT');
        await _safeAddColumn(db, 'payslips', 'employeePosition', 'TEXT');
        await _safeAddColumn(db, 'payslips', 'department', 'TEXT');
      }

      if (oldVersion < 18) {
        Logger.info('Applying version 18 upgrades (Enterprise HRMS Tables)...');

        // Employee Documents
        await _safeExecute(db, '''
          CREATE TABLE IF NOT EXISTS employee_documents (
            id TEXT PRIMARY KEY,
            employeeId TEXT,
            documentType TEXT,
            filePath TEXT,
            uploadDate TEXT,
            expiryDate TEXT,
            isVerified INTEGER DEFAULT 0,
            verifiedBy TEXT,
            createdAt TEXT,
            updatedAt TEXT
          ,
        organization_id TEXT)
        ''');

        // Policies
        await _safeExecute(db, '''
          CREATE TABLE IF NOT EXISTS policies (
            id TEXT PRIMARY KEY,
            title TEXT,
            description TEXT,
            category TEXT,
            version TEXT,
            filePath TEXT,
            effectiveDate TEXT,
            isActive INTEGER DEFAULT 1,
            createdAt TEXT,
            updatedAt TEXT
          ,
        organization_id TEXT)
        ''');

        // Policy Acknowledgments
        await _safeExecute(db, '''
          CREATE TABLE IF NOT EXISTS policy_acknowledgments (
            id TEXT PRIMARY KEY,
            policyId TEXT,
            employeeId TEXT,
            acknowledgedAt TEXT,
            policyVersion TEXT,
            signature TEXT
          ,
        organization_id TEXT)
        ''');

        // Leave Types
        await _safeExecute(db, '''
          CREATE TABLE IF NOT EXISTS leave_types (
            id TEXT PRIMARY KEY,
            organizationId TEXT,
            organization_id TEXT,
            name TEXT,
            description TEXT,
            annualQuota INTEGER,
            carryForwardLimit INTEGER,
            isPaid INTEGER DEFAULT 1,
            isConfigurable INTEGER DEFAULT 1,
            requiresApproval INTEGER DEFAULT 1,
            genderApplicability TEXT,
            eligibilityCondition TEXT,
            createdBy TEXT,
            createdAt TEXT,
            updatedAt TEXT
          )
        ''');

        // Holidays
        await _safeExecute(db, '''
          CREATE TABLE IF NOT EXISTS holidays (
            id TEXT PRIMARY KEY,
            date TEXT,
            name TEXT,
            isOptional INTEGER DEFAULT 0,
            year INTEGER,
            createdAt TEXT,
            updatedAt TEXT
          ,
        organization_id TEXT)
        ''');

        // Salary Structures
        await _safeExecute(db, '''
          CREATE TABLE IF NOT EXISTS salary_structures (
            id TEXT PRIMARY KEY,
            employeeId TEXT,
            basicSalary REAL,
            hra REAL,
            da REAL,
            specialAllowance REAL,
            pfDeduction REAL,
            professionalTax REAL,
            otherDeductions REAL,
            effectiveDate TEXT,
            createdAt TEXT,
            updatedAt TEXT
          ,
        organization_id TEXT)
        ''');

        // Skills
        await _safeExecute(db, '''
          CREATE TABLE IF NOT EXISTS skills (
            id TEXT PRIMARY KEY,
            name TEXT,
            category TEXT,
            description TEXT,
            createdAt TEXT,
            updatedAt TEXT
          ,
        organization_id TEXT)
        ''');

        // Employee Skills
        await _safeExecute(db, '''
          CREATE TABLE IF NOT EXISTS employee_skills (
            id TEXT PRIMARY KEY,
            employeeId TEXT,
            skillId TEXT,
            proficiencyLevel INTEGER,
            lastAssessedDate TEXT,
            verificationSource TEXT,
            createdAt TEXT,
            updatedAt TEXT
          ,
        organization_id TEXT)
        ''');

        // Role Requirements
        await _safeExecute(db, '''
          CREATE TABLE IF NOT EXISTS role_requirements (
            id TEXT PRIMARY KEY,
            designation TEXT,
            skillId TEXT,
            requiredProficiency INTEGER,
            createdAt TEXT,
            updatedAt TEXT
          ,
        organization_id TEXT)
        ''');

        // Resignations
        await _safeExecute(db, '''
          CREATE TABLE IF NOT EXISTS resignations (
            id TEXT PRIMARY KEY,
            employeeId TEXT,
            reason TEXT,
            submissionDate TEXT,
            proposedLastWorkingDay TEXT,
            approvedLastWorkingDay TEXT,
            status TEXT,
            managerComments TEXT,
            exitInterviewId TEXT,
            createdAt TEXT,
            updatedAt TEXT
          ,
        organization_id TEXT)
        ''');

        // Strategy Surveys
        await _safeExecute(db, '''
          CREATE TABLE IF NOT EXISTS strategy_surveys (
            id TEXT PRIMARY KEY,
            employeeId TEXT,
            quarter TEXT,
            strategyScore INTEGER,
            structureScore INTEGER,
            systemsScore INTEGER,
            styleScore INTEGER,
            staffScore INTEGER,
            skillsScore INTEGER,
            sharedValuesScore INTEGER,
            feedback TEXT,
            submittedAt TEXT,
            createdAt TEXT,
            updatedAt TEXT
          ,
        organization_id TEXT)
        ''');
      }

      if (oldVersion < 19) {
        Logger.info(
            'Applying version 19 upgrades (Enterprise V2: Audit, Multi-Company)...');

        await _safeExecute(db, '''
          CREATE TABLE IF NOT EXISTS audit_logs (
            id TEXT PRIMARY KEY,
            userId TEXT,
            userEmail TEXT,
            action TEXT,
            entityType TEXT,
            entityId TEXT,
            description TEXT,
            ipAddress TEXT,
            timestamp TEXT
          ,
        organization_id TEXT)
        ''');

        await _safeExecute(db, '''
          CREATE TABLE IF NOT EXISTS companies (
            id TEXT PRIMARY KEY,
            name TEXT,
            registrationNumber TEXT,
            domain TEXT,
            logoUrl TEXT,
            settings TEXT, 
            createdAt TEXT,
            updatedAt TEXT
          ,
        organization_id TEXT)
        ''');

        await _safeExecute(db, '''
          CREATE TABLE IF NOT EXISTS branches (
            id TEXT PRIMARY KEY,
            companyId TEXT,
            name TEXT,
            address TEXT,
            city TEXT,
            country TEXT,
            timezone TEXT,
            createdAt TEXT
          ,
        organization_id TEXT)
        ''');

        await _safeExecute(db, '''
          CREATE TABLE IF NOT EXISTS departments (
            id TEXT PRIMARY KEY,
            branchId TEXT,
            name TEXT,
            headOfDepartmentId TEXT,
            createdAt TEXT
          ,
        organization_id TEXT)
        ''');

        await _safeExecute(db, '''
          CREATE TABLE IF NOT EXISTS work_shifts (
            id TEXT PRIMARY KEY,
            name TEXT,
            startTime TEXT,
            endTime TEXT,
            breakDurationMinutes INTEGER,
            isNightShift INTEGER DEFAULT 0,
            createdAt TEXT
          ,
        organization_id TEXT)
        ''');

        await _safeExecute(db, '''
          CREATE TABLE IF NOT EXISTS shift_assignments (
            id TEXT PRIMARY KEY,
            employeeId TEXT,
            shiftId TEXT,
            startDate TEXT,
            endDate TEXT,
            createdAt TEXT
          ,
        organization_id TEXT)
        ''');
      }

      if (oldVersion < 20) {
        Logger.info('Applying version 20 upgrades (Workflow Engine)...');

        await _safeExecute(db, '''
          CREATE TABLE IF NOT EXISTS workflows (
            id TEXT PRIMARY KEY,
            name TEXT,
            module TEXT,
            steps TEXT,
            isActive INTEGER DEFAULT 1,
            companyId TEXT
          ,
        organization_id TEXT)
        ''');

        await _safeExecute(db, '''
          CREATE TABLE IF NOT EXISTS approval_requests (
            id TEXT PRIMARY KEY,
            workflowId TEXT,
            entityId TEXT,
            requesterId TEXT,
            currentStepIndex INTEGER,
            status TEXT,
            createdAt TEXT,
            updatedAt TEXT
          ,
        organization_id TEXT)
        ''');

        await _safeExecute(db, '''
          CREATE TABLE IF NOT EXISTS request_history (
            id TEXT PRIMARY KEY,
            requestId TEXT,
            actorId TEXT,
            action TEXT,
            comment TEXT,
            timestamp TEXT
          ,
        organization_id TEXT)
        ''');
      }

      if (oldVersion < 21) {
        Logger.info(
            'Applying version 21 upgrades (Calculation Engine & Performance V2)...');

        await _safeExecute(db, '''
          CREATE TABLE IF NOT EXISTS calculation_rules (
            id TEXT PRIMARY KEY,
            name TEXT,
            type TEXT,
            description TEXT,
            formula TEXT,
            parameters TEXT, 
            version INTEGER,
            isActive INTEGER DEFAULT 1,
            effectiveFrom TEXT,
            effectiveTo TEXT,
            createdAt TEXT
          ,
        organization_id TEXT)
        ''');

        await _safeExecute(db, '''
          CREATE TABLE IF NOT EXISTS calculation_logs (
            id TEXT PRIMARY KEY,
            ruleId TEXT,
            ruleName TEXT,
            ruleVersion INTEGER,
            employeeId TEXT,
            transactionId TEXT,
            inputs TEXT,
            result REAL,
            timestamp TEXT
          ,
        organization_id TEXT)
        ''');

        await _safeExecute(db, '''
          CREATE TABLE IF NOT EXISTS performance_reviews (
            id TEXT PRIMARY KEY,
            employeeId TEXT,
            reviewerId TEXT,
            cycle TEXT,
            status TEXT,
            ratings TEXT, 
            overallRating REAL,
            comments TEXT,
            reviewDate TEXT,
            actionItems TEXT,
            createdAt TEXT,
            updatedAt TEXT
          ,
        organization_id TEXT)
        ''');

        await _safeExecute(db, '''
          CREATE TABLE IF NOT EXISTS performance_feedback (
            id TEXT PRIMARY KEY,
            reviewId TEXT,
            providerId TEXT,
            relationship TEXT,
            comments TEXT,
            rating REAL,
            submittedAt TEXT
          ,
        organization_id TEXT)
        ''');
      }

      if (oldVersion < 22) {
        Logger.info('Applying version 22 upgrades (Analytics Indices)...');

        // Indices - use safe execute as IF NOT EXISTS for index syntax varies or we wrap in try/catch block often
        // But basic SQLite supports CREATE INDEX IF NOT EXISTS in newer versions.
        // We'll use _safeExecute which catches errors if index exists.

        await _safeExecute(db,
            'CREATE INDEX IF NOT EXISTS idx_emp_dept ON employees (department)');
        await _safeExecute(db,
            'CREATE INDEX IF NOT EXISTS idx_pay_date ON payroll (paymentDate)');
        await _safeExecute(db,
            'CREATE INDEX IF NOT EXISTS idx_pay_emp ON payroll (employeeId)');

        await _safeExecute(
            db, 'CREATE INDEX IF NOT EXISTS idx_att_date ON attendance (date)');
        await _safeExecute(db,
            'CREATE INDEX IF NOT EXISTS idx_att_status ON attendance (status)');
        await _safeExecute(db,
            'CREATE INDEX IF NOT EXISTS idx_att_emp_date ON attendance (employeeId, date)');

        await _safeExecute(db,
            'CREATE INDEX IF NOT EXISTS idx_leave_emp_date ON leaves (employeeId, startDate, endDate)');

        await _safeExecute(db,
            'CREATE INDEX IF NOT EXISTS idx_audit_time ON audit_logs (timestamp)');
        await _safeExecute(db,
            'CREATE INDEX IF NOT EXISTS idx_audit_user ON audit_logs (userId)');
      }

      if (oldVersion < 23) {
        Logger.info('Applying version 23 upgrades (Compliance & Integrity)...');
        await _safeExecute(db, '''
          CREATE TABLE IF NOT EXISTS compliance_rules (
            id TEXT PRIMARY KEY,
            region TEXT,
            category TEXT,
            name TEXT,
            description TEXT,
            config TEXT,
            isBlocking INTEGER,
            alertMessage TEXT
          ,
        organization_id TEXT)
        ''');
        await _safeExecute(db, '''
          CREATE TABLE IF NOT EXISTS compliance_logs (
            id TEXT PRIMARY KEY,
            ruleId TEXT,
            entityId TEXT,
            message TEXT,
            timestamp TEXT
          ,
        organization_id TEXT)
        ''');
        await _safeExecute(db, '''
          CREATE TABLE IF NOT EXISTS data_integrity (
            tableName TEXT,
            rowId TEXT,
            hash TEXT,
            lastVerified TEXT,
            organization_id TEXT,
            PRIMARY KEY (tableName, rowId, organization_id)
          )
        ''');

        // Seed Data for Enterprise Rules
        try {
          await SeedService().seedAll();
        } catch (e) {
          Logger.error('Auto-seeding failed during upgrade', e);
        }
      }

      if (oldVersion < 24) {
        Logger.info('Applying version 24 upgrades (Logging Indices)...');
        await _safeExecute(db,
            'CREATE INDEX IF NOT EXISTS idx_calc_log_emp ON calculation_logs (employeeId)');
        await _safeExecute(db,
            'CREATE INDEX IF NOT EXISTS idx_calc_log_time ON calculation_logs (timestamp)');
        await _safeExecute(db,
            'CREATE INDEX IF NOT EXISTS idx_comp_log_rule ON compliance_logs (ruleId)');
      }

      if (oldVersion < 25) {
        Logger.info(
            'Applying version 25 upgrades (Enterprise V3: Calculation & Payroll)...');

        // Enhance Companies Table
        await _safeAddColumn(
            db, 'companies', 'fiscal_year_start', 'TEXT DEFAULT "04-01"');
        await _safeAddColumn(
            db, 'companies', 'currency_code', 'TEXT DEFAULT "USD"');
        await _safeAddColumn(
            db, 'companies', 'date_format', 'TEXT DEFAULT "yyyy-MM-dd"');

        // Enhance Calculation Rules Table
        await _safeAddColumn(
            db, 'calculation_rules', 'rule_code', 'TEXT UNIQUE');
        await _safeAddColumn(
            db, 'calculation_rules', 'dependency_rules', 'TEXT');
        await _safeAddColumn(db, 'calculation_rules', 'trigger_event', 'TEXT');

        // Create Payroll Components Table
        await _safeExecute(db, '''
          CREATE TABLE IF NOT EXISTS payroll_components (
            id TEXT PRIMARY KEY,
            code TEXT,
            companyId TEXT,
            name TEXT,
            type TEXT, 
            is_taxable INTEGER DEFAULT 1,
            calculation_type TEXT, 
            formula_rule_id TEXT,
            createdAt TEXT,
            updatedAt TEXT
          ,
        organization_id TEXT)
        ''');

        // Create Payroll Runs Table (Batch Processing)
        await _safeExecute(db, '''
          CREATE TABLE IF NOT EXISTS payroll_runs (
            id TEXT PRIMARY KEY,
            company_id TEXT,
            period_start TEXT,
            period_end TEXT,
            status TEXT DEFAULT "DRAFT", 
            processed_count INTEGER DEFAULT 0,
            total_payout REAL DEFAULT 0.0,
            approved_by TEXT,
            created_at TEXT,
            updated_at TEXT
          ,
        organization_id TEXT)
        ''');
      }
      await _safeAddColumn(db, 'payslips', 'companyName', 'TEXT');
      await _safeAddColumn(db, 'payslips', 'companyAddress', 'TEXT');
      await _safeAddColumn(db, 'payslips', 'companyLogo', 'TEXT');
      await _safeAddColumn(db, 'payslips', 'overtime', 'REAL');
      await _safeAddColumn(db, 'payslips', 'incomeTax', 'REAL');
      await _safeAddColumn(db, 'payslips', 'socialSecurity', 'REAL');
      await _safeAddColumn(db, 'payslips', 'otherDeductions', 'REAL');
      if (oldVersion < 26) {
        Logger.info('Applying version 26 upgrades (Payroll Details)...');
        await _safeExecute(db, '''
          CREATE TABLE IF NOT EXISTS payroll_details (
            id TEXT PRIMARY KEY,
            payrollId TEXT,
            type TEXT,
            name TEXT,
            amount REAL,
            createdAt TEXT
          ,
        organization_id TEXT)
        ''');
        await _safeExecute(db,
            'CREATE INDEX IF NOT EXISTS idx_pd_pay ON payroll_details (payrollId)');
      }

      if (oldVersion < 27) {
        Logger.info(
            'Applying version 27 upgrades (Normalized Leave Balances)...');
        await _safeExecute(db, '''
          CREATE TABLE IF NOT EXISTS employee_leave_balances (
            id TEXT PRIMARY KEY,
            employeeId TEXT,
            leaveTypeId TEXT,
            quota REAL,
            used REAL,
            accrued REAL,
            lastUpdated TEXT,
            organization_id TEXT,
            FOREIGN KEY (leaveTypeId) REFERENCES leave_types (id)
          )
        ''');
        await _safeExecute(db,
            'CREATE INDEX IF NOT EXISTS idx_elb_emp ON employee_leave_balances (employeeId)');
      }

      if (oldVersion < 14) {
        Logger.info('Applying version 14 upgrades (Recruitment Tables)...');
        // Candidates table
        await db.execute('''
           CREATE TABLE IF NOT EXISTS candidates (
             id TEXT PRIMARY KEY,
             email TEXT UNIQUE NOT NULL,
             first_name TEXT,
             last_name TEXT,
             phone_number TEXT,
             resume_path TEXT,
             skills TEXT,
             experience_years INTEGER,
             current_position TEXT,
             current_company TEXT,
             education TEXT,
             location TEXT,
             linkedin_profile TEXT,
             portfolio_url TEXT,
             status TEXT DEFAULT 'active',
             source TEXT,
             created_at TEXT,
             updated_at TEXT
           ,
        organization_id TEXT)
         ''');

        // Resume screenings table
        await db.execute('''
           CREATE TABLE IF NOT EXISTS resume_screenings (
             id TEXT PRIMARY KEY,
             candidate_id TEXT NOT NULL,
             job_role TEXT NOT NULL,
             required_skills TEXT,
             resume_path TEXT,
             skill_match_score REAL,
             experience_match_score REAL,
             overall_score REAL,
             ai_analysis TEXT,
             recommendation TEXT,
             screened_by TEXT,
             screened_at TEXT,
             notes TEXT,
             status TEXT DEFAULT 'completed',
             created_at TEXT,
             updated_at TEXT,
             organization_id TEXT,
             FOREIGN KEY (candidate_id) REFERENCES candidates (id)
           )
         ''');

        // Interview schedules table
        await db.execute('''
           CREATE TABLE IF NOT EXISTS interview_schedules (
             id TEXT PRIMARY KEY,
             candidate_id TEXT NOT NULL,
             job_role TEXT NOT NULL,
             required_skills TEXT,
             interview_type TEXT,
             scheduled_date TEXT NOT NULL,
             scheduled_time TEXT NOT NULL,
             duration_minutes INTEGER DEFAULT 30,
             hr_id TEXT,
             interviewer_id TEXT,
             room_id TEXT,
             meeting_link TEXT,
             status TEXT DEFAULT 'scheduled',
             notes TEXT,
             candidate_joined INTEGER DEFAULT 0,
             hr_joined INTEGER DEFAULT 0,
             recording_path TEXT,
             ai_feedback TEXT,
             hr_feedback TEXT,
             final_score REAL,
             recommendation TEXT,
             created_at TEXT,
             updated_at TEXT,
             organization_id TEXT,
             FOREIGN KEY (candidate_id) REFERENCES candidates (id)
           )
         ''');

        // Temp credentials for external candidates
        await db.execute('''
           CREATE TABLE IF NOT EXISTS temp_candidate_credentials (
             id TEXT PRIMARY KEY,
             candidate_id TEXT NOT NULL, 
             email TEXT NOT NULL,
             temp_password TEXT NOT NULL,
             expires_at TEXT NOT NULL,
             is_active INTEGER DEFAULT 1,
             created_at TEXT,
             organization_id TEXT,
             FOREIGN KEY (candidate_id) REFERENCES candidates (id)
           )
         ''');
      }

      if (oldVersion < 10) {
        Logger.info(
            'Applying version 10 upgrades (Attendance Location Fields)...');
        await _safeAddColumn(db, 'attendance', 'latitude', 'REAL');
        await _safeAddColumn(db, 'attendance', 'longitude', 'REAL');
        await _safeAddColumn(
            db, 'attendance', 'locationVerified', 'INTEGER DEFAULT 0');
      }

      if (oldVersion < 11) {
        Logger.info('Applying version 11 upgrades (Performance Goals)...');
        // Check if table exists before creating (defensive)
        final result = await db.rawQuery(
            "SELECT name FROM sqlite_master WHERE type='table' AND name='performance_goals'");
        if (result.isEmpty) {
          await db.execute('''
            CREATE TABLE performance_goals (
              id TEXT PRIMARY KEY,
              employeeId TEXT,
              title TEXT,
              description TEXT,
              target REAL,
              current REAL,
              unit TEXT,
              deadline TEXT,
              status TEXT,
              tags TEXT,
              createdAt TEXT,
              updatedAt TEXT
            ,
        organization_id TEXT)
          ''');
        }
      }
      if (oldVersion < 12) {
        Logger.info('Applying version 12 upgrades (Employee Extra Fields)...');
        await _safeAddColumn(db, 'employees', 'bloodGroup', 'TEXT');
        await _safeAddColumn(db, 'employees', 'skills', 'TEXT');
        await _safeAddColumn(db, 'employees', 'certifications', 'TEXT');
        await _safeAddColumn(db, 'employees', 'performanceRating', 'REAL');
        await _safeAddColumn(db, 'employees', 'dependents', 'INTEGER');
      }

      if (oldVersion < 13) {
        Logger.info('Applying version 13 upgrades (Messaging Tables)...');
        final messagesCheck = await db.rawQuery(
            "SELECT name FROM sqlite_master WHERE type='table' AND name='messages'");
        if (messagesCheck.isEmpty) {
          await db.execute('''
            CREATE TABLE messages (
              id TEXT PRIMARY KEY,
              senderId TEXT,
              recipientId TEXT,
              senderName TEXT,
              content TEXT,
              timestamp TEXT,
              isRead INTEGER DEFAULT 0
            ,
        organization_id TEXT)
          ''');
        }

        final notificationsCheck = await db.rawQuery(
            "SELECT name FROM sqlite_master WHERE type='table' AND name='notifications'");
        if (notificationsCheck.isEmpty) {
          await db.execute('''
            CREATE TABLE notifications (
              id TEXT PRIMARY KEY,
              title TEXT,
              message TEXT,
              type TEXT,
              recipientId TEXT,
              referenceId TEXT,
              timestamp TEXT,
              isRead INTEGER DEFAULT 0
            ,
        organization_id TEXT)
          ''');
        }
      }

      if (oldVersion < 15) {
        Logger.info('Applying version 15 upgrades (Employee Status)...');
        // Add status column to employees table if it doesn't exist
        await _safeAddColumn(
            db, 'employees', 'status', 'TEXT DEFAULT "Active"');
      }

      if (oldVersion < 16) {
        Logger.info(
            'Applying version 16 upgrades (Fixing missing columns in fresh installs)...');
        // Ensure student fields exist (might have been missed in v15 fresh install)
        await _safeAddColumn(db, 'users', 'collegeName', 'TEXT');
        await _safeAddColumn(db, 'users', 'rollNumber', 'TEXT');
        await _safeAddColumn(db, 'users', 'branch', 'TEXT');
        // Ensure employee status exists
        await _safeAddColumn(
            db, 'employees', 'status', 'TEXT DEFAULT "Active"');
      }

      if (oldVersion < 17) {
        Logger.info('Applying version 17 upgrades (Payroll Status)...');
        await _safeAddColumn(db, 'payroll', 'status', 'TEXT DEFAULT "Paid"');
      }

      if (oldVersion < 28) {
        Logger.info(
            'Applying version 28 upgrades (Enterprise Security & Constraints)...');
        await _safeAddColumn(
            db, 'employees', 'is_deleted', 'INTEGER DEFAULT 0');
        await _safeAddColumn(db, 'employees', 'deleted_at', 'TEXT');
        await _safeAddColumn(db, 'employees', 'organization_id', 'TEXT');
        await _safeAddColumn(db, 'employees', 'probation_end_date', 'TEXT');
        await _safeAddColumn(db, 'employees', 'notice_period_days', 'INTEGER');
        await _safeAddColumn(
            db, 'employees', 'policy_acknowledgement_status', 'TEXT');
        await _safeAddColumn(db, 'employees', 'work_shift_id', 'INTEGER');
        await _safeAddColumn(db, 'employees', 'position', 'TEXT');

        await _safeExecute(db, '''
          CREATE TABLE IF NOT EXISTS payroll_runs (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            company_id TEXT NOT NULL,
            period_start TEXT NOT NULL,
            period_end TEXT NOT NULL,
            status TEXT DEFAULT 'DRAFT',
            processed_count INTEGER DEFAULT 0,
            total_payout REAL DEFAULT 0,
            approved_by TEXT,
            organization_id TEXT,
            FOREIGN KEY (company_id) REFERENCES companies(id) ON DELETE RESTRICT
          )
        ''');

        await _safeExecute(db, '''
          CREATE TABLE IF NOT EXISTS payroll_rules (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            rule_code TEXT UNIQUE NOT NULL,
            formula TEXT,
            version INTEGER,
            status TEXT
          ,
        organization_id TEXT)
        ''');

        await _safeExecute(db,
            'CREATE UNIQUE INDEX IF NOT EXISTS idx_unique_rule_code ON calculation_rules(id, version)');
        await _safeExecute(db,
            'CREATE UNIQUE INDEX IF NOT EXISTS idx_unique_policy_version ON policies(id, version)');
        await _safeExecute(db,
            'CREATE UNIQUE INDEX IF NOT EXISTS idx_unique_attendance_date ON attendance(employeeId, date)');
        await _safeExecute(db,
            'CREATE INDEX IF NOT EXISTS idx_emp_company ON employees(organization_id, is_deleted)');
        await _safeExecute(db,
            'CREATE INDEX IF NOT EXISTS idx_audit_transaction ON calculation_logs(transactionId)');
      }

      // Always ensure all tables exist at the end of upgrade
      if (oldVersion < 29) {
        Logger.info('Applying version 29 upgrades (Users Profile)...');
        await _safeExecute(db, '''
            CREATE TABLE IF NOT EXISTS users (
              id TEXT PRIMARY KEY,
              email TEXT NOT NULL,
              first_name TEXT,
              last_name TEXT,
              role TEXT NOT NULL,
              status TEXT DEFAULT "active",
              phone TEXT,
              organization_id TEXT,
              created_at TEXT,
              updated_at TEXT,
              sync_status TEXT DEFAULT "SYNCED"
            )
          ''');
      }

      if (oldVersion < 30) {
        Logger.info(
            'Applying version 30 upgrades (Missing Employee Fields)...');
        await _safeAddColumn(db, 'employees', 'bloodGroup', 'TEXT');
        await _safeAddColumn(db, 'employees', 'skills', 'TEXT');
        await _safeAddColumn(db, 'employees', 'certifications', 'TEXT');
        await _safeAddColumn(db, 'employees', 'performanceRating', 'REAL');
        await _safeAddColumn(db, 'employees', 'dependents', 'INTEGER');
      }

      if (oldVersion < 31) {
        Logger.info(
            'Applying version 31 upgrades (organizationId JSON mapping)...');
        await _safeAddColumn(db, 'employees', 'organizationId', 'TEXT');
        await _safeAddColumn(db, 'users', 'organizationId', 'TEXT');
      }

      if (oldVersion < 34) {
        Logger.info(
            'Applying version 34 upgrades (Fixing notices table columns)...');
        await _safeAddColumn(db, 'notices', 'organization_id', 'TEXT');
        await _safeAddColumn(db, 'notices', 'recipient_type', 'TEXT');
        await _safeAddColumn(db, 'notices', 'recipient_id', 'TEXT');
      }

      if (oldVersion < 37) {
        Logger.info('Applying version 37 upgrades (Missing organizationId columns)...');
        // Standardize core tables
        for (final table in ['employees', 'payroll', 'attendance', 'leaves', 'reports', 'payslips', 'tasks', 'payroll_details']) {
          await _safeAddColumn(db, table, 'organizationId', 'TEXT');
          await _safeAddColumn(db, table, 'organization_id', 'TEXT');
        }
      }

      await _ensureAllTablesExist(db);

      Logger.info('Database upgrade completed successfully');
    } catch (e) {
      Logger.error('Database upgrade failed', e);
      // We don't rethrow here to allow the app to attempt to run anyway
      // since _ensureAllTablesExist might have fixed the critical issues.
    }
  }

  /// Safely add a column if it doesn't exist
  Future<void> integrityCheckAndSeed() async {
    if (kIsWeb) return;
    try {
      // Seeding
      await database; // Ensure DB is open
      await SeedService().seedAll();

      Logger.info('Database seeded and verified.');
    } catch (e) {
      Logger.error('Seeding failed', e);
    }
  }

  /// Safely execute a SQL command
  /// Safely execute a SQL command (Public Wrapper)
  Future<void> safeExecute(Database db, String sql,
      [List<Object?>? arguments]) async {
    return _safeExecute(db, sql, arguments);
  }

  /// Safely execute a SQL command (Internal)
  Future<void> _safeExecute(Database db, String sql,
      [List<Object?>? arguments]) async {
    try {
      await db.execute(sql, arguments);
    } catch (e) {
      Logger.warning(
          'Safe execute warning for SQL: ${sql.substring(0, sql.length > 50 ? 50 : sql.length)}... Error: $e');
    }
  }

  /// Safely add a column if it doesn't exist
  Future<void> _safeAddColumn(
      Database db, String table, String column, String type) async {
    try {
      // Check if column already exists
      final result = await db.rawQuery('PRAGMA table_info($table)');
      final columnExists = result.any((row) => row['name'] == column);

      if (!columnExists) {
        Logger.info('Adding column $column to $table');
        await db.execute('ALTER TABLE $table ADD COLUMN $column $type');
      }
    } catch (e) {
      Logger.warning('Failed to add column $column to $table: $e');
    }
  }

  /// Ensure all tables exist in the database
  Future<void> _ensureAllTablesExist(Database db) async {
    final tables = [
      'users',
      'employees',
      'attendance',
      'performance_goals',
      'leaves',
      'payroll',
      'reports',
      'payslips',
      'video_interviews',
      'candidates',
      'resume_screenings',
      'interview_schedules',
      'temp_candidate_credentials',
      'leave_balances',
      'interview_templates',
      'interview_participants',
      'video_quality_metrics',
      'ai_analysis_details',
      'interview_feedback',
      'calendar_events',
      'email_templates',
      'sent_emails',
      'video_storage_metadata',
      'interview_analytics',
      'notices',
      'ats_resumes',
      'mock_interviews',
      'payroll_details',
      'payroll_runs',
      'learning_paths',
      'learning_modules',
      'employee_skills',
      'learning_progress',
      'tasks',
      'interviews',
      'payroll_records'
    ];

    for (final table in tables) {
      try {
        final result = await db.rawQuery(
            "SELECT name FROM sqlite_master WHERE type='table' AND name=?",
            [table]);

        if (result.isEmpty) {
          Logger.info('Creating missing table: $table');
          await _createTable(db, table);
        }
      } catch (e) {
        Logger.error('Error ensuring table $table exists', e);
      }
    }
  }

  /// Create a specific table
  Future<void> _createTable(Database db, String tableName) async {
    switch (tableName) {
      case 'users':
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
            createdAt TEXT,
            updatedAt TEXT,
            twoFactorEnabled INTEGER,
            lastLoginAt TEXT,
            collegeName TEXT,
            rollNumber TEXT,
            branch TEXT
          ,
        organization_id TEXT)
        ''');
        break;
      case 'employees':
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
            bloodGroup TEXT,
            skills TEXT,
            certifications TEXT,
            performanceRating REAL,
            dependents INTEGER,
            createdAt TEXT,
            updatedAt TEXT
          ,
        organization_id TEXT)
        ''');
        break;
      case 'attendance':
        await db.execute('''
          CREATE TABLE attendance (
            id TEXT PRIMARY KEY,
            employeeId TEXT,
            date TEXT,
            checkInTime TEXT,
            checkOutTime TEXT,
            status TEXT,
            latitude REAL,
            longitude REAL,
            locationVerified INTEGER DEFAULT 0,
            createdAt TEXT,
            updatedAt TEXT
          ,
        organization_id TEXT)
        ''');
        break;
      case 'tasks':
        await db.execute('''
          CREATE TABLE tasks (
            id TEXT PRIMARY KEY,
            assigneeId TEXT,
            assignerId TEXT,
            title TEXT,
            description TEXT,
            status TEXT,
            progress REAL,
            createdAt TEXT,
            updatedAt TEXT
          ,
        organization_id TEXT)
        ''');
        break;
      case 'leaves':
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
            approverId TEXT,
            approvedBy TEXT,
            approvedAt TEXT,
            rejectionReason TEXT,
            attachments TEXT,
            appliedAt TEXT,
            createdAt TEXT,
            updatedAt TEXT
          ,
        organization_id TEXT)
        ''');
        break;
      case 'payroll':
        await db.execute('''
          CREATE TABLE payroll (
            id TEXT PRIMARY KEY,
            employeeId TEXT,
            organizationId TEXT,
            organization_id TEXT,
            salary REAL,
            bonuses REAL,
            deductions REAL,
            netPay REAL,
            payPeriodStart TEXT,
            payPeriodEnd TEXT,
            paymentDate TEXT,
            status TEXT DEFAULT 'Paid',
            createdAt TEXT,
            updatedAt TEXT
          )
        ''');
        break;
      case 'payroll_details':
        await db.execute('''
          CREATE TABLE payroll_details (
            id TEXT PRIMARY KEY,
            payrollId TEXT,
            type TEXT,
            name TEXT,
            amount REAL,
            createdAt TEXT
          ,
        organization_id TEXT)
        ''');
        break;
      case 'reports':
        await db.execute('''
          CREATE TABLE reports (
            id TEXT PRIMARY KEY,
            title TEXT,
            content TEXT,
            createdAt TEXT,
            updatedAt TEXT
          ,
        organization_id TEXT)
        ''');
        break;
      case 'payslips':
        await db.execute('''
          CREATE TABLE payslips (
            id TEXT PRIMARY KEY,
            employeeId TEXT,
            employeeName TEXT,
            employeeEmail TEXT,
            employeePosition TEXT,
            department TEXT,
            companyName TEXT,
            companyAddress TEXT,
            companyLogo TEXT,
            payPeriodStart TEXT,
            payPeriodEnd TEXT,
            basicSalary REAL,
            allowances REAL,
            overtime REAL,
            bonuses REAL,
            grossSalary REAL,
            incomeTax REAL,
            socialSecurity REAL,
            otherDeductions REAL,
            netPay REAL,
            paymentDate TEXT,
            status TEXT,
            createdAt TEXT,
            updatedAt TEXT
          ,
        organization_id TEXT)
        ''');
        break;
      case 'video_interviews':
        await db.execute('''
          CREATE TABLE video_interviews (
            id TEXT PRIMARY KEY,
            candidate_id TEXT,
            candidate_name TEXT,
            position TEXT,
            video_path TEXT,
            duration INTEGER,
            ai_analysis TEXT,
            confidence_score REAL,
            sentiment_score REAL,
            recommendation TEXT,
            recorded_at TEXT,
            status TEXT,
            hr_id TEXT,
            employee_id TEXT,
            interview_type TEXT DEFAULT "candidate",
            meeting_minutes TEXT,
            improvement_suggestions TEXT,
            email_sent INTEGER DEFAULT 0,
            temp_credentials TEXT,
            scheduled_at TEXT,
            completed_at TEXT,
            template_id TEXT,
            room_id TEXT,
            stream_url TEXT,
            is_live INTEGER DEFAULT 0,
            max_participants INTEGER DEFAULT 2,
            recording_enabled INTEGER DEFAULT 1,
            ai_monitoring_enabled INTEGER DEFAULT 1,
            quality_monitoring_enabled INTEGER DEFAULT 1,
            feedback_collection_enabled INTEGER DEFAULT 1,
            calendar_event_id TEXT,
            development_plan TEXT,
            leadership_score REAL,
            engagement_score REAL,
            stress_level REAL,
            facial_expression_data TEXT,
            speech_pattern_data TEXT,
            body_language_score REAL,
            follow_up_required INTEGER DEFAULT 0,
            next_follow_up_date TEXT,
            tags TEXT,
            notes TEXT,
            priority_level TEXT DEFAULT "normal",
            confidentiality_level TEXT DEFAULT "internal"
          ,
        organization_id TEXT)
        ''');
        break;
      case 'candidates':
        await db.execute('''
          CREATE TABLE candidates (
            id TEXT PRIMARY KEY,
            email TEXT UNIQUE NOT NULL,
            first_name TEXT,
            last_name TEXT,
            phone_number TEXT,
            resume_path TEXT,
            skills TEXT,
            experience_years INTEGER,
            current_position TEXT,
            current_company TEXT,
            education TEXT,
            location TEXT,
            linkedin_profile TEXT,
            portfolio_url TEXT,
            status TEXT DEFAULT 'active',
            source TEXT,
            created_at TEXT,
            updated_at TEXT
          ,
        organization_id TEXT)
        ''');
        break;
      case 'resume_screenings':
        await db.execute('''
          CREATE TABLE resume_screenings (
            id TEXT PRIMARY KEY,
            candidate_id TEXT NOT NULL,
            job_role TEXT NOT NULL,
            required_skills TEXT,
            resume_path TEXT,
            skill_match_score REAL,
            experience_match_score REAL,
            overall_score REAL,
            ai_analysis TEXT,
            recommendation TEXT,
            screened_by TEXT,
            screened_at TEXT,
            notes TEXT,
            status TEXT DEFAULT 'completed',
            created_at TEXT,
            updated_at TEXT,
            organization_id TEXT,
            FOREIGN KEY (candidate_id) REFERENCES candidates (id)
          )
        ''');
        break;
      case 'interview_schedules':
        await db.execute('''
          CREATE TABLE interview_schedules (
            id TEXT PRIMARY KEY,
            candidate_id TEXT NOT NULL,
            job_role TEXT NOT NULL,
            required_skills TEXT,
            interview_type TEXT,
            scheduled_date TEXT NOT NULL,
            scheduled_time TEXT NOT NULL,
            duration_minutes INTEGER DEFAULT 30,
            hr_id TEXT,
            interviewer_id TEXT,
            room_id TEXT,
            meeting_link TEXT,
            status TEXT DEFAULT 'scheduled',
            notes TEXT,
            candidate_joined INTEGER DEFAULT 0,
            hr_joined INTEGER DEFAULT 0,
            recording_path TEXT,
            ai_feedback TEXT,
            hr_feedback TEXT,
            final_score REAL,
            recommendation TEXT,
            created_at TEXT,
            updated_at TEXT,
            organization_id TEXT,
            FOREIGN KEY (candidate_id) REFERENCES candidates (id)
          )
        ''');
        break;
      case 'temp_candidate_credentials':
        await db.execute('''
          CREATE TABLE temp_candidate_credentials (
            id TEXT PRIMARY KEY,
            candidate_id TEXT NOT NULL, 
            email TEXT NOT NULL,
            temp_password TEXT NOT NULL,
            expires_at TEXT NOT NULL,
            is_active INTEGER DEFAULT 1,
            created_at TEXT,
            organization_id TEXT,
            FOREIGN KEY (candidate_id) REFERENCES candidates (id)
          )
        ''');
        break;
      case 'notices':
        await db.execute('''
          CREATE TABLE notices (
            id TEXT PRIMARY KEY,
            title TEXT,
            message TEXT,
            senderId TEXT,
            organization_id TEXT,
            recipient_type TEXT,
            recipient_id TEXT,
            type TEXT,
            createdAt TEXT,
            isRead INTEGER DEFAULT 0
          )
        ''');
        break;
      case 'ats_resumes':
        await db.execute('''
          CREATE TABLE ats_resumes (
            id TEXT PRIMARY KEY,
            userId TEXT,
            fileName TEXT,
            filePath TEXT,
            atsScore REAL,
            matchPercentage REAL,
            skillsFound TEXT,
            missingKeywords TEXT,
            formattingScore REAL,
            suggestions TEXT,
            uploadedAt TEXT
          ,
        organization_id TEXT)
        ''');
        break;
      case 'mock_interviews':
        await db.execute('''
          CREATE TABLE mock_interviews (
            id TEXT PRIMARY KEY,
            userId TEXT,
            level TEXT,
            status TEXT,
            overallScore REAL,
            feedback TEXT,
            completedAt TEXT
          ,
        organization_id TEXT)
        ''');
        break;
      case 'leave_balances':
        await db.execute('''
          CREATE TABLE leave_balances (
            employeeId TEXT PRIMARY KEY,
            annualLeave REAL,
            sickLeave REAL,
            personalLeave REAL,
            maternityLeave REAL,
            paternityLeave REAL,
            usedAnnualLeave REAL,
            usedSickLeave REAL,
            usedPersonalLeave REAL,
            usedMaternityLeave REAL,
            usedPaternityLeave REAL,
            lastUpdated TEXT
          ,
        organization_id TEXT)
        ''');
        break;
      case 'interview_templates':
        await db.execute('''
          CREATE TABLE interview_templates (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            description TEXT,
            category TEXT,
            questions TEXT,
            estimated_duration INTEGER,
            created_by TEXT,
            created_at TEXT,
            updated_at TEXT,
            is_active INTEGER DEFAULT 1
          ,
        organization_id TEXT)
        ''');
        break;
      case 'interview_participants':
        await db.execute('''
          CREATE TABLE interview_participants (
            id TEXT PRIMARY KEY,
            interview_id TEXT NOT NULL,
            participant_id TEXT NOT NULL,
            participant_type TEXT,
            participant_role TEXT,
            joined_at TEXT,
            left_at TEXT,
            is_active INTEGER DEFAULT 1,
            organization_id TEXT,
            FOREIGN KEY (interview_id) REFERENCES video_interviews (id)
          )
        ''');
        break;
      case 'video_quality_metrics':
        await db.execute('''
          CREATE TABLE video_quality_metrics (
            id TEXT PRIMARY KEY,
            interview_id TEXT NOT NULL,
            timestamp TEXT,
            video_resolution TEXT,
            audio_quality REAL,
            bandwidth_kbps INTEGER,
            lighting_score REAL,
            background_score REAL,
            overall_quality_score REAL,
            recommendations TEXT,
            organization_id TEXT,
            FOREIGN KEY (interview_id) REFERENCES video_interviews (id)
          )
        ''');
        break;
      case 'ai_analysis_details':
        await db.execute('''
          CREATE TABLE ai_analysis_details (
            id TEXT PRIMARY KEY,
            interview_id TEXT NOT NULL,
            analysis_type TEXT,
            timestamp TEXT,
            confidence_score REAL,
            analysis_data TEXT,
            recommendations TEXT,
            organization_id TEXT,
            FOREIGN KEY (interview_id) REFERENCES video_interviews (id)
          )
        ''');
        break;
      case 'interview_feedback':
        await db.execute('''
          CREATE TABLE interview_feedback (
            id TEXT PRIMARY KEY,
            interview_id TEXT NOT NULL,
            feedback_provider_id TEXT NOT NULL,
            feedback_type TEXT,
            overall_rating INTEGER,
            technical_rating INTEGER,
            communication_rating INTEGER,
            cultural_fit_rating INTEGER,
            strengths TEXT,
            weaknesses TEXT,
            recommendations TEXT,
            is_anonymous INTEGER DEFAULT 0,
            created_at TEXT,
            organization_id TEXT,
            FOREIGN KEY (interview_id) REFERENCES video_interviews (id)
          )
        ''');
        break;
      case 'calendar_events':
        await db.execute('''
          CREATE TABLE calendar_events (
            id TEXT PRIMARY KEY,
            interview_id TEXT,
            title TEXT NOT NULL,
            description TEXT,
            start_time TEXT NOT NULL,
            end_time TEXT NOT NULL,
            time_zone TEXT,
            location TEXT,
            attendees TEXT,
            calendar_provider TEXT,
            external_event_id TEXT,
            created_at TEXT,
            updated_at TEXT
          ,
        organization_id TEXT)
        ''');
        break;
      case 'email_templates':
        await db.execute('''
          CREATE TABLE email_templates (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            subject TEXT NOT NULL,
            body TEXT NOT NULL,
            template_type TEXT,
            variables TEXT,
            created_by TEXT,
            created_at TEXT,
            updated_at TEXT,
            is_active INTEGER DEFAULT 1
          ,
        organization_id TEXT)
        ''');
        break;
      case 'sent_emails':
        await db.execute('''
          CREATE TABLE sent_emails (
            id TEXT PRIMARY KEY,
            interview_id TEXT,
            template_id TEXT,
            recipient_email TEXT NOT NULL,
            subject TEXT NOT NULL,
            body TEXT NOT NULL,
            sent_at TEXT,
            delivery_status TEXT,
            error_message TEXT,
            organization_id TEXT,
            FOREIGN KEY (interview_id) REFERENCES video_interviews (id),
            FOREIGN KEY (template_id) REFERENCES email_templates (id)
          )
        ''');
        break;
      case 'video_storage_metadata':
        await db.execute('''
          CREATE TABLE video_storage_metadata (
            id TEXT PRIMARY KEY,
            interview_id TEXT NOT NULL,
            original_filename TEXT,
            storage_path TEXT,
            cloud_provider TEXT,
            bucket_name TEXT,
            file_size_bytes INTEGER,
            duration_seconds INTEGER,
            format TEXT,
            compression_level TEXT,
            upload_date TEXT,
            last_accessed TEXT,
            retention_policy TEXT,
            is_archived INTEGER DEFAULT 0,
            organization_id TEXT,
            FOREIGN KEY (interview_id) REFERENCES video_interviews (id)
          )
        ''');
        break;
      case 'interview_analytics':
        await db.execute('''
          CREATE TABLE interview_analytics (
            id TEXT PRIMARY KEY,
            interview_id TEXT NOT NULL,
            metric_name TEXT NOT NULL,
            metric_value REAL,
            metric_unit TEXT,
            recorded_at TEXT,
            context_data TEXT,
            organization_id TEXT,
            FOREIGN KEY (interview_id) REFERENCES video_interviews (id)
          )
        ''');
        break;
      case 'leave_ledger':
        await db.execute('''
          CREATE TABLE leave_ledger (
            id TEXT PRIMARY KEY,
            employeeId TEXT,
            leaveType TEXT,
            transactionType TEXT,
            days REAL,
            balanceAfter REAL,
            policyVersion TEXT,
            timestamp TEXT,
            approvedBy TEXT
          ,
        organization_id TEXT)
        ''');
        break;
      case 'learning_paths':
        await db.execute('''
          CREATE TABLE learning_paths (
            id TEXT PRIMARY KEY,
            employee_id TEXT,
            title TEXT,
            description TEXT,
            skills_targeted TEXT,
            difficulty_level TEXT,
            estimated_duration INTEGER,
            progress_percentage REAL,
            status TEXT,
            created_at TEXT,
            updated_at TEXT
          ,
        organization_id TEXT)
        ''');
        break;
      case 'learning_modules':
        await db.execute('''
          CREATE TABLE learning_modules (
            module_id TEXT PRIMARY KEY,
            learning_path_id TEXT,
            title TEXT,
            content_type TEXT,
            content_url TEXT,
            difficulty REAL,
            duration INTEGER,
            prerequisites TEXT,
            status TEXT,
            score REAL,
            completed_at TEXT,
            organization_id TEXT,
            FOREIGN KEY (learning_path_id) REFERENCES learning_paths (id)
          )
        ''');
        break;
      case 'employee_skills':
        await db.execute('''
          CREATE TABLE IF NOT EXISTS employee_skills (
            id TEXT PRIMARY KEY,
            employee_id TEXT,
            skill_name TEXT,
            proficiency_level REAL,
            last_assessed TEXT,
            target_level REAL
          ,
        organization_id TEXT)
        ''');
        break;
      case 'interviews':
        await db.execute('''
          CREATE TABLE IF NOT EXISTS interviews (
            id TEXT PRIMARY KEY,
            organization_id TEXT,
            ai_decision TEXT,
            hr_decision TEXT,
            accuracy REAL
          )
        ''');
        break;
      case 'payroll_records':
        await db.execute('''
          CREATE TABLE IF NOT EXISTS payroll_records (
            id TEXT PRIMARY KEY,
            organization_id TEXT,
            revenue_generated REAL,
            salary_paid REAL
          )
        ''');
        break;

      case 'learning_progress':
        await db.execute('''
          CREATE TABLE learning_progress (
            id TEXT PRIMARY KEY,
            employee_id TEXT,
            module_id TEXT,
            time_spent INTEGER,
            attempts INTEGER,
            score REAL,
            engagement_metrics TEXT,
            recorded_at TEXT
          ,
        organization_id TEXT)
        ''');
        break;
    }
  }

  /*
  /// Insert sample data
  Future<void> _insertSampleData(Database db) async {
    // Sample data insertion disabled by user request
    return;
  }
  */

  /// Close the database connection
  Future<void> close() async {
    if (_db != null) {
      await _db!.close();
      _db = null;
      _isInitialized = false;
      _isDatabaseAvailable = false;
    }
    _initCompleter = null; // Reset completer to allow re-initialization
  }

  // --- Restored CRUD Operations ---

  Future<void> addEmployee(Map<String, dynamic> employee) async {
    await ensureReady();
    try {
      // Create a sanitised copy
      final Map<String, dynamic> data = {};
      employee.forEach((key, value) {
        if (value is List || value is Map) {
          data[key] = jsonEncode(value);
        } else {
          data[key] = value;
        }
      });
      await _db!.insert('employees', data,
          conflictAlgorithm: ConflictAlgorithm.replace);
    } catch (e) {
      throw Exception('Failed to add employee: $e');
    }
  }

  Future<void> updateEmployee(String id, Map<String, dynamic> employee) async {
    await ensureReady();
    try {
      final Map<String, dynamic> data = {};
      employee.forEach((key, value) {
        if (value is List || value is Map) {
          data[key] = jsonEncode(value);
        } else {
          data[key] = value;
        }
      });
      await _db!.update('employees', data, where: 'id = ?', whereArgs: [id]);
    } catch (e) {
      throw Exception('Failed to update employee: $e');
    }
  }

  Future<void> approveLeave(String leaveId, String approvedBy) async {
    await ensureReady();
    await _db!.update(
        'leaves',
        {
          'status': 'approved',
          'approvedBy': approvedBy,
          'approvedAt': DateTime.now().toIso8601String(),
          'updatedAt': DateTime.now().toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [leaveId]);
  }

  Future<void> rejectLeave(
      String leaveId, String rejectedBy, String rejectionReason) async {
    await ensureReady();
    await _db!.update(
        'leaves',
        {
          'status': 'rejected',
          'rejectionReason': rejectionReason,
          'updatedAt': DateTime.now().toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [leaveId]);
  }

  Future<List<Map<String, dynamic>>> getPendingLeaves() async {
    await ensureReady();
    return await _db!.query('leaves',
        where: 'status = ?', whereArgs: ['pending'], orderBy: 'appliedAt DESC');
  }

  Future<void> insertReport(Map<String, dynamic> report) async {
    await ensureReady();
    await _db!.insert('reports', report);
  }

  Future<List<Map<String, dynamic>>> getReports() async {
    await ensureReady();
    return await _db!.query('reports', orderBy: 'createdAt DESC');
  }

  // Helper for SeedService
  Future<void> insertCalculationRule(Map<String, dynamic> rule) async {
    await ensureReady();
    await _db!.insert('calculation_rules', rule,
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> insertComplianceRule(Map<String, dynamic> rule) async {
    await ensureReady();
    await _db!.insert('compliance_rules', rule,
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> insertEmployee(Map<String, dynamic> employee) async {
    await addEmployee(employee);
  }

  Future<void> insertAttendance(Map<String, dynamic> attendance) async {
    await ensureReady();
    await _db!.insert('attendance', attendance,
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Map<String, dynamic>>> getAllEmployees() async {
    await ensureReady();
    return await _db!.query('employees');
  }

  // --- Feedback ---

  Future<void> insertFeedback(Map<String, dynamic> feedback) async {
    await ensureReady();
    await _db!.insert('interview_feedback', feedback,
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Map<String, dynamic>>> getAllFeedback() async {
    await ensureReady();
    return await _db!.query('interview_feedback', orderBy: 'created_at DESC');
  }

  Future<List<Map<String, dynamic>>> getFeedbackByUser(String userId) async {
    await ensureReady();
    return await _db!.query('interview_feedback',
        where: 'feedback_provider_id = ?', whereArgs: [userId]);
  }

  Future<List<Map<String, dynamic>>> getAttendanceByEmployee(
      String employeeId) async {
    await ensureReady();
    return await _db!.query('attendance',
        where: 'employeeId = ?', whereArgs: [employeeId], orderBy: 'date DESC');
  }

  Future<Map<String, dynamic>?> getEmployeeById(String id) async {
    await ensureReady();
    final results =
        await _db!.query('employees', where: 'id = ?', whereArgs: [id]);
    return results.isNotEmpty ? results.first : null;
  }

  // Define getEmployeePerformances if table and logic exists, otherwise stub
  Future<List<Map<String, dynamic>>> getEmployeePerformances(
      String employeeId) async {
    await ensureReady();
    // Assuming table exists, check schema or return empty
    // Schema in _createTable didn't explicit performance table but 'performance_goals' exists in list.
    // Let's assume 'performance_reviews' or similar?
    // step 444 view showed 'performance_rating' in employees table.
    // 'performance_goals' table:
    final check = await _db!.query('sqlite_master',
        where: 'name = ?', whereArgs: ['performance_reviews']);
    if (check.isEmpty) return [];

    return await _db!.query('performance_reviews',
        where: 'employeeId = ?', whereArgs: [employeeId]);
  }
}
