import 'package:hr360/services/unified_database_service.dart';
import 'package:hr360/models/employee_json_serializable.dart';
import 'package:hr360/services/validation_service.dart'; // Added
import 'package:hr360/services/audit_service.dart'; // Added
import 'package:hr360/utils/logger.dart';
import 'package:hr360/models/audit_log.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';
import 'dart:convert';
import 'dart:math' as math;
import 'package:url_launcher/url_launcher.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class EmployeeService {
  final UnifiedDatabaseService _dbService = UnifiedDatabaseService();
  final ValidationService _validationService = ValidationService(); // Added
  final AuditService _auditService = AuditService(); // Added
  final Uuid _uuid = const Uuid();

  Future<Database> get _db async => await _dbService.database;

  Future<List<Employee>> getEmployees({String? organizationId}) async {
    try {
      final db = await _db;
      List<Map<String, dynamic>> maps;
      
      if (organizationId != null) {
        maps = await db.query('employees', 
          where: 'organization_id = ? OR organizationId = ? OR organization_id IS NULL', 
          whereArgs: [organizationId, organizationId]);
      } else {
        maps = await db.query('employees');
      }
      
      final Map<String, Employee> employeeMap = {};
      
      // 1. Load Local Employees
      for (final data in maps) {
        try {
          final mutableData = parseDbRow(data);
          final emp = Employee.fromJson(mutableData);
          employeeMap[emp.id] = emp;
        } catch (e) {
          Logger.warning('Skipping invalid local employee record (ID: ${data['id']}): $e');
        }
      }

      // 2. Load Remote Employees and Users and Merge
      try {
        Logger.info('Fetching employees and users from Firestore for org: $organizationId');
        
        if (organizationId != null) {
          final employeeCollections = ['employees', 'users'];
          final idFields = ['organization_id', 'organizationId', 'tenant_id', 'tenantId'];
          
          for (var collection in employeeCollections) {
            final List<Future<QuerySnapshot>> queries = idFields.map((field) => 
               FirebaseFirestore.instance.collection(collection).where(field, isEqualTo: organizationId).get()
            ).toList();
            
            final snapshots = await Future.wait(queries);
            for (var snapshot in snapshots) {
              _processSnapshot(snapshot, employeeMap);
            }
          }
        } else {
          final snapshots = await Future.wait([
            FirebaseFirestore.instance.collection('employees').get(),
            FirebaseFirestore.instance.collection('users').get(),
          ]);
          for (var snapshot in snapshots) {
            _processSnapshot(snapshot, employeeMap);
          }
        }
      } catch (e) {
        Logger.error('Failed to fetch from Firestore, relying on local data', e);
      }
      
      return employeeMap.values.toList();
    } catch (e) {
      Logger.error('Error in getEmployees', e);
      return [];
    }
  }

  void _processSnapshot(QuerySnapshot snapshot, Map<String, Employee> employeeMap) {
    for (var doc in snapshot.docs) {
      final data = doc.data() as Map<String, dynamic>;
      
      // Standardize ID fields for the Employee model
      final orgId = data['organization_id'] ?? data['organizationId'] ?? data['tenantId'] ?? data['tenant_id'];
      if (orgId != null) {
        data['tenantId'] = orgId;
        data['organizationId'] = orgId;
        data['organization_id'] = orgId;
      }
      
      if (data['id'] == null) {
        data['id'] = doc.id;
      }
      
      try {
        final employee = _safeEmployeeFromJson(data);
        employeeMap[employee.id] = employee;
        // Update local cache
        _cacheEmployeeLocal(employee);
      } catch (e) {
        Logger.warning('Failed to parse remote entry (ID: ${doc.id}): $e');
      }
    }
  }

  // Helper to parse Employee even if it's a "lite" record from the users collection
  Employee _safeEmployeeFromJson(Map<String, dynamic> json) {
    final now = DateTime.now();
    
    // Ensure critical required fields for Employee model are present
    final Map<String, dynamic> safeData = Map<String, dynamic>.from(json);
    
    safeData['userId'] ??= safeData['id'] ?? '';
    safeData['employeeId'] ??= 'USER_${safeData['id']?.toString().substring(0, 4) ?? "NEW"}';
    safeData['firstName'] ??= safeData['first_name'] ?? 'New';
    safeData['lastName'] ??= safeData['last_name'] ?? 'User';
    safeData['email'] ??= '';
    safeData['dateOfBirth'] ??= now.subtract(const Duration(days: 365 * 25)).toIso8601String();
    safeData['gender'] ??= 'Not Specified';
    safeData['maritalStatus'] ??= 'single';
    safeData['address'] ??= '';
    safeData['city'] ??= '';
    safeData['state'] ??= '';
    safeData['postalCode'] ??= '';
    safeData['country'] ??= '';
    safeData['department'] ??= 'General';
    safeData['designation'] ??= safeData['role'] ?? 'Member';
    safeData['joiningDate'] ??= now.toIso8601String();
    safeData['employmentType'] ??= 'fullTime';
    safeData['salary'] ??= 0.0;
    safeData['createdAt'] ??= now.toIso8601String();
    safeData['updatedAt'] ??= now.toIso8601String();

    return Employee.fromJson(safeData);
  }

  Future<void> _cacheEmployeeLocal(Employee employee) async {
    try {
      final db = await _db;
      final Map<String, dynamic> data = Map<String, dynamic>.from(employee.toJson());
      
      final Map<String, dynamic> dbData = {};
      data.forEach((key, value) {
        if (value is List || value is Map) {
          dbData[key] = json.encode(value);
        } else {
          dbData[key] = value;
        }
      });
      
      // Map tenantId to database columns
      if (dbData.containsKey('tenantId')) {
         final tId = dbData['tenantId'];
         dbData['organization_id'] = tId;
         dbData['organizationId'] = tId;
         dbData.remove('tenantId');
      }
      
      await db.insert('employees', dbData, conflictAlgorithm: ConflictAlgorithm.replace);
    } catch (e) {
       Logger.warning('Failed to cache employee locally: $e');
    }
  }

  Future<Employee?> getEmployeeById(String id) async {
    try {
      final db = await _db;
      final results = await db.query(
        'employees',
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      
      if (results.isNotEmpty) {
        return Employee.fromJson(parseDbRow(results.first));
      }
      return null;
    } catch (e) {
      Logger.error('Error fetching employee by ID: $id', e);
      return null;
    }
  }

  Future<Employee?> getEmployeeByUserId(String userId) async {
    try {
      final db = await _db;
      final results = await db.query(
        'employees',
        where: 'userId = ?',
        whereArgs: [userId],
        limit: 1,
      );
      
      if (results.isNotEmpty) {
        return Employee.fromJson(parseDbRow(results.first));
      }
      return null;
    } catch (e) {
      Logger.error('Error fetching employee by User ID: $userId', e);
      return null;
    }
  }
  
  // Helper to parse complex DB fields from JSON strings
  Map<String, dynamic> parseDbRow(Map<String, dynamic> row) {
    final Map<String, dynamic> mutableData = Map<String, dynamic>.from(row);
    
    // Standardize tenantId for JSON mapping
    final orgId = mutableData['organization_id'] ?? mutableData['organizationId'] ?? mutableData['tenantId'];
    if (orgId != null) {
        mutableData['tenantId'] = orgId;
    }

    final jsonFields = ['skills', 'certifications', 'documents', 'personalDetails'];
    
    for (final field in jsonFields) {
      if (mutableData[field] != null && mutableData[field] is String) {
        try {
          final strValue = mutableData[field] as String;
          if (strValue.isNotEmpty) {
            mutableData[field] = json.decode(strValue);
          } else {
            mutableData[field] = field == 'personalDetails' ? {} : [];
          }
        } catch (e) {
          Logger.warning('EmployeeService: Failed to decode JSON for field $field: $e');
          mutableData[field] = field == 'personalDetails' ? {} : [];
        }
      } else if (mutableData[field] == null) {
        mutableData[field] = field == 'personalDetails' ? {} : [];
      }
    }
    
    // Safety check for common null fields triggering JSON errors
    // ONLY replace nulls with '' if the field is expected to be a string.
    final stringFields = ['firstName', 'lastName', 'email', 'tenantId', 'organizationId', 'organization_id', 'employeeId', 'userId', 'gender', 'maritalStatus', 'address', 'city', 'state', 'postalCode', 'country', 'department', 'designation', 'employmentType'];
    for (final key in stringFields) {
       if (mutableData[key] == null) mutableData[key] = '';
    }
    
    // Ensure non-nullable complex fields have defaults if null in DB
    if (mutableData['salary'] == null) mutableData['salary'] = 0.0;
    if (mutableData['dateOfBirth'] == null || mutableData['dateOfBirth'].toString().isEmpty) mutableData['dateOfBirth'] = DateTime(1990, 1, 1).toIso8601String();
    if (mutableData['joiningDate'] == null || mutableData['joiningDate'].toString().isEmpty) mutableData['joiningDate'] = DateTime.now().toIso8601String();
    if (mutableData['maritalStatus'] == null || mutableData['maritalStatus'].toString().isEmpty) mutableData['maritalStatus'] = 'single';
    if (mutableData['employmentType'] == null || mutableData['employmentType'].toString().isEmpty) mutableData['employmentType'] = 'fullTime';
    if (mutableData['gender'] == null || mutableData['gender'].toString().isEmpty) mutableData['gender'] = 'Not Specified';

    return mutableData;
  }

  // Validation Helper
  Future<void> _validateEmployee(Employee employee) async {
    // Validate Email
    final emailRes = _validationService.validateEmail(employee.email);
    if (!emailRes.isValid) throw Exception(emailRes.message);

    // Validate Phone (if present)
    if (employee.phoneNumber != null && employee.phoneNumber!.isNotEmpty) {
       final phoneRes = _validationService.validatePhoneNumber(employee.phoneNumber!);
       if (!phoneRes.isValid) throw Exception(phoneRes.message);
    }

    // Check Duplicate Email
    final db = await _db;
    final duplicates = await db.query(
      'employees', 
      where: 'email = ? AND id != ?',
      whereArgs: [employee.email, employee.id],
    );
    if (duplicates.isNotEmpty) throw Exception('Email already exists');
  }

  Future<int> addEmployee(Employee employee, {String? performedByUserId}) async {
    try {
      final db = await _db;
      
      await _validateEmployee(employee);

      // Convert to JSON and ensure ID is present
      final Map<String, dynamic> data = Map<String, dynamic>.from(employee.toJson());
      if (data['id'] == null || data['id'].isEmpty) {
         data['id'] = _uuid.v4();
      }

      // Serialize complex types (List/Map) to JSON strings for SQLite
      final Map<String, dynamic> dbData = {};
      data.forEach((key, value) {
        if (value is List || value is Map) {
          dbData[key] = json.encode(value);
        } else {
          dbData[key] = value;
        }
      });
      
      // Map tenantId to database columns
      if (dbData.containsKey('tenantId')) {
         final tId = dbData['tenantId'];
         dbData['organization_id'] = tId;
         dbData['organizationId'] = tId;
         dbData.remove('tenantId');
      }

      await db.insert(
        'employees', 
        dbData,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      // Audit Log
      await _auditService.logAction(
        userId: performedByUserId ?? 'system',
        userEmail: 'system', // Replace with real context
        action: AuditAction.create,
        entityType: 'Employee',
        entityId: data['id'],
        description: 'Employee created: ${employee.firstName} ${employee.lastName}'
      );

      return 1;
    } catch (e) {
      Logger.error('Error adding employee', e);
      throw e; // Rethrow for UI to handle
    }
  }

  Future<void> createEmployee(Employee employee, {required String role, String? organizationId, String? performedByUserId}) async {
    try {
      final auth = FirebaseAuth.instance;
      if (auth.currentUser == null) throw Exception('Admin must be signed in to create an employee');
      
      String uid;
      String generatedPassword;
      
      // Generate a secure random password for the employee
      final random = math.Random.secure();
      final chars = 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789!@#\$%^&*()';
      generatedPassword = List.generate(12, (index) => chars[random.nextInt(chars.length)]).join();

      // Initialize secondary app
      final mainApp = Firebase.app();
      final secondaryApp = await Firebase.initializeApp(
        name: 'SecondaryApp',
        options: mainApp.options,
      );

      try {
        final secondaryAuth = FirebaseAuth.instanceFor(app: secondaryApp);
        final userCredential = await secondaryAuth.createUserWithEmailAndPassword(
          email: employee.email,
          password: generatedPassword,
        );
        uid = userCredential.user!.uid;

        // Create user document in Firestore to bypass claims dependency
        try {
          await FirebaseFirestore.instance.collection('users').doc(uid).set({
            'first_name': employee.firstName,
            'last_name': employee.lastName,
            'email': employee.email,
            'role': role,
            'status': 'active',
            'phone': employee.phoneNumber ?? '',
            'organization_id': organizationId,
            'must_change_password': true,
            'created_at': FieldValue.serverTimestamp(),
            'updated_at': FieldValue.serverTimestamp(),
          });
        } catch (e) {
          Logger.warning('Failed to create user document in Firestore (continuing locally): $e');
        }
      } finally {
        await secondaryApp.delete();
      }

      // Assign uid and organizationId to employee
      final newEmployee = employee.copyWith(
        id: uid, 
        userId: uid,
        tenantId: organizationId,
      );

      // Add to local DB & global employees collection
      await addEmployee(newEmployee, performedByUserId: performedByUserId);
      
      // CRITICAL: Save directly to Firestore with organization_id so the user profile exists on the backend
      try {
        final employeeJson = newEmployee.toJson();
        if (organizationId != null) employeeJson['organization_id'] = organizationId;
        await FirebaseFirestore.instance.collection('employees').doc(newEmployee.id).set(employeeJson);
      } catch (e) {
        Logger.warning('Failed to sync employee creation to Firestore (SyncEngine will retry later): $e');
      }

        // Prepare email
        final subject = Uri.encodeComponent('HR360 Employee Account');
        final bodyText = '''Hello ${employee.firstName},
        
Your HR360 employee account has been successfully created.

Login URL:
https://hr360.app/login

Email: ${employee.email}
Password: $generatedPassword

Please login using the above credentials.
After your first login, you will be asked to change your password.

Regards,
HR Team''';
        final body = Uri.encodeComponent(bodyText);

        final String gmailUrl = 'https://mail.google.com/mail/?view=cm&fs=1&to=${employee.email}&su=$subject&body=$body';

        if (await canLaunchUrl(Uri.parse(gmailUrl))) {
          await launchUrl(Uri.parse(gmailUrl), mode: LaunchMode.externalApplication);
        } else {
          Logger.warning('Could not launch Gmail compose URL - opening standard mailto');
          final Uri mailtoUri = Uri(
            scheme: 'mailto',
            path: employee.email,
            queryParameters: {
              'subject': 'HR360 Employee Account',
              'body': bodyText,
            },
          );
          if (await canLaunchUrl(mailtoUri)) {
             await launchUrl(mailtoUri);
          } else {
             Logger.error('Could not launch any mail client');
          }
        }
    } catch (e) {
      Logger.error('Error creating employee account', e);
      throw Exception('Failed to create employee account: ${e.toString()}');
    }
  }

  Future<int> insertEmployee(Employee employee) async {
     return addEmployee(employee);
  }

  Future<int> updateEmployee(Employee employee, {String? performedByUserId}) async {
    try {
      final db = await _db;
      
      await _validateEmployee(employee);

      final Map<String, dynamic> data = Map<String, dynamic>.from(employee.toJson());
      
      // Serialize complex types (List/Map) to JSON strings for SQLite
      final Map<String, dynamic> dbData = {};
      data.forEach((key, value) {
        if (value is List || value is Map) {
          dbData[key] = json.encode(value);
        } else {
          dbData[key] = value;
        }
      });

      // Map tenantId to database columns
      if (dbData.containsKey('tenantId')) {
         final tId = dbData['tenantId'];
         dbData['organization_id'] = tId;
         dbData['organizationId'] = tId;
         dbData.remove('tenantId');
      }

      final rowsAffected = await db.update(
        'employees',
        dbData,
        where: 'id = ?',
        whereArgs: [employee.id],
      );

      if (rowsAffected > 0) {
        await _auditService.logAction(
          userId: performedByUserId ?? 'system',
          userEmail: 'system',
          action: AuditAction.update,
          entityType: 'Employee',
          entityId: employee.id,
          description: 'Employee updated: ${employee.firstName} ${employee.lastName}'
        );
      }

      return rowsAffected; 
    } catch (e) {
      Logger.error('Error updating employee', e);
      throw e;
    }
  }

  Future<int> deleteEmployee(String id, {String? performedByUserId}) async {
    try {
      final db = await _db;
      final rowsDeleted = await db.delete(
        'employees',
        where: 'id = ?',
        whereArgs: [id],
      );

      if (rowsDeleted > 0) {
        await _auditService.logAction(
          userId: performedByUserId ?? 'system',
          userEmail: 'system',
          action: AuditAction.delete,
          entityType: 'Employee',
          entityId: id,
          description: 'Employee deleted'
        );
      }

      return rowsDeleted;
    } catch (e) {
      Logger.error('Error deleting employee', e);
      return -1;
    }
  }
}

