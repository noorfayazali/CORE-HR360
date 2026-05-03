import 'dart:async';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb, ChangeNotifier;
// import 'package:crypto/crypto.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
// import 'package:supabase_flutter/supabase_flutter.dart' as supabase;
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:cloud_firestore/cloud_firestore.dart';

// import 'package:sqflite/sqflite.dart' show Database;

import '../models/user.dart';
import '../models/employee_json_serializable.dart';
import 'employee_service.dart';
import '../utils/logger.dart';
import 'unified_database_service.dart';
// import 'supabase_auth_service.dart';
// import 'cloud_sync_service.dart';

// Platform detection getters
bool get isWindows => Platform.isWindows;
bool get isLinux => Platform.isLinux;
bool get isMacOS => Platform.isMacOS;
bool get isMobile => Platform.isAndroid || Platform.isIOS;

class AuthService extends ChangeNotifier {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  // Database? _db; // Unused
  User? _currentUser;
  final LocalAuthentication _localAuth = LocalAuthentication();
  // final SupabaseAuthService _supabaseAuth = SupabaseAuthService();
  final firebase_auth.FirebaseAuth _firebaseAuth = firebase_auth.FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  User? get currentUser => _currentUser;

  // For testing purposes only
  void setCurrentUserForTesting(User user) {
    _currentUser = user;
    notifyListeners();
  }

  bool get isAuthenticated => _currentUser != null;

/*
  /// Ensure we have a valid, open database connection
  Future<Database> _getValidDb() async {
    if (kIsWeb) {
      throw Exception('Database not supported on web');
    }

    if (_db != null && _db!.isOpen) {
      return _db!;
    }

    Logger.info('AuthService: Database null or closed, re-initializing...');
    final databaseService = UnifiedDatabaseService();
    await databaseService.ensureReady();
    _db = databaseService.db;
    
    if (_db == null || !_db!.isOpen) {
      throw Exception('Failed to recover database connection');
    }
    
    return _db!;
  }
*/

  Future<bool> checkAuthStatus() async {
    // Check Firebase session
    final session = _firebaseAuth.currentUser;
    if (session != null) {
      // If we have a session, try to load user profile
      await _loadCurrentUser();
      return isAuthenticated;
    }
    return false;
  }

  static bool isPasswordStrong(String password) {
    final hasUppercase = password.contains(RegExp(r'[A-Z]'));
    final hasLowercase = password.contains(RegExp(r'[a-z]'));
    final hasDigit = password.contains(RegExp(r'\d'));
    final hasSpecialChar = password.contains(RegExp(r'[!@#$%^&*(),.?":{}|<>]'));
    final hasMinLength = password.length >= 8;
    return hasUppercase && hasLowercase && hasDigit && hasSpecialChar && hasMinLength;
  }

  Future<void> initialize() async {
    Logger.info('AuthService: initialize called');

    // Ensure Supabase is ready (handled in main.dart)
    // Check current auth status
    await checkAuthStatus();
  }

  /// Initialize with an already initialized database service
  Future<void> initializeWithDatabase(UnifiedDatabaseService databaseService) async {
    Logger.info('AuthService: initializeWithDatabase called');
    if (!kIsWeb) {
      try {
        await databaseService.ensureReady();
        // _db = databaseService.db;
      } catch (e) {
        Logger.error('AuthService: Failed to initialize from provided database service: $e');
      }
    }
    await checkAuthStatus();
  }

  Future<void> _loadCurrentUser() async {
    Logger.info('AuthService: _loadCurrentUser called');
    try {
      final firebaseUser = _firebaseAuth.currentUser;
      if (firebaseUser == null) {
        _currentUser = null;
        notifyListeners();
        return;
      }

      // Fetch metadata from Firestore users collection
      final userDoc = await _firestore.collection('users').doc(firebaseUser.uid).get();
      
      if (!userDoc.exists) {
         Logger.warning('AuthService: No user document found for uid: ${firebaseUser.uid}. Attempting to hydrate from Employees collection.');
         
         try {
             // Fix: If an admin created this Employee, they exist in `employees` but not `users`.
             // Let's find their employee record and auto-create the `users` document!
             final employeeQuery = await _firestore.collection('employees').where('email', isEqualTo: firebaseUser.email).limit(1).get();
             
             if (employeeQuery.docs.isNotEmpty) {
                 final empData = employeeQuery.docs.first.data();
                 final organizationId = empData['organization_id'];
                 
                 final newUserData = {
                     'first_name': empData['firstName'] ?? '',
                     'last_name': empData['lastName'] ?? '',
                     'email': firebaseUser.email,
                     'role': 'EMPLOYEE',
                     'status': 'active',
                     'phone': empData['phoneNumber'] ?? '',
                     'organization_id': organizationId,
                     'created_at': FieldValue.serverTimestamp(),
                     'updated_at': FieldValue.serverTimestamp(),
                 };
                 
                 await _firestore.collection('users').doc(firebaseUser.uid).set(newUserData);
                 Logger.info('AuthService: Auto-hydrated missing Users document for ${firebaseUser.email}');
                 
                 // Now we can safely load the newly created document
                 _currentUser = User(
                     id: firebaseUser.uid,
                     email: firebaseUser.email ?? '',
                     firstName: newUserData['first_name'] as String,
                     lastName: newUserData['last_name'] as String,
                     role: UserRole.employee,
                     status: UserStatus.active,
                     organizationId: organizationId as String?,
                     mustChangePassword: true,
                     createdAt: DateTime.now(),
                     updatedAt: DateTime.now(),
                 );
                 notifyListeners();
                 return;
             }
         } catch (e) {
             Logger.error('AuthService: Failed to hydrate user from Employees: ', e);
         }

         try {
             // NEW: Hydrate from Candidates collection for external candidates
             final candidateQuery = await _firestore.collection('candidates').where('email', isEqualTo: firebaseUser.email).limit(1).get();
             
             if (candidateQuery.docs.isNotEmpty) {
                 final candData = candidateQuery.docs.first.data();
                 final organizationId = candData['organization_id'] ?? candData['organizationId'];
                 
                 final newUserData = {
                     'first_name': candData['firstName'] ?? candData['first_name'] ?? 'Candidate',
                     'last_name': candData['lastName'] ?? candData['last_name'] ?? 'External',
                     'email': firebaseUser.email,
                     'role': 'CANDIDATE',
                     'status': 'active',
                     'organization_id': organizationId,
                     'must_change_password': true,
                     'created_at': FieldValue.serverTimestamp(),
                     'updated_at': FieldValue.serverTimestamp(),
                 };
                 
                 await _firestore.collection('users').doc(firebaseUser.uid).set(newUserData);
                 Logger.info('AuthService: Auto-hydrated missing Users document for Candidate ${firebaseUser.email}');
                 
                 _currentUser = User(
                     id: firebaseUser.uid,
                     email: firebaseUser.email ?? '',
                     firstName: newUserData['first_name'] as String,
                     lastName: newUserData['last_name'] as String,
                     role: UserRole.candidate,
                     status: UserStatus.active,
                     organizationId: organizationId as String?,
                     mustChangePassword: true,
                     createdAt: DateTime.now(),
                     updatedAt: DateTime.now(),
                 );
                 notifyListeners();
                 return;
             }
         } catch (e) {
             Logger.error('AuthService: Failed to hydrate user from Candidates: ', e);
         }
         
         // FINAL FALLBACK: If hydration failed (e.g Web index error) or no employee record found, create a blank profile.
         Logger.warning('AuthService: Creating Emergency Blank Profile for ${firebaseUser.email}');
         final fallbackData = {
             'first_name': 'New',
             'last_name': 'User',
             'email': firebaseUser.email,
             'role': 'EMPLOYEE',
             'status': 'active',
             'organization_id': null, // Need manual assignment later or join code
             'created_at': FieldValue.serverTimestamp(),
             'updated_at': FieldValue.serverTimestamp(),
         };
         
         await _firestore.collection('users').doc(firebaseUser.uid).set(fallbackData);
         
         _currentUser = User(
             id: firebaseUser.uid,
             email: firebaseUser.email ?? '',
             firstName: fallbackData['first_name'] as String,
             lastName: fallbackData['last_name'] as String,
             role: UserRole.employee,
             status: UserStatus.active,
             organizationId: null,
             mustChangePassword: true,
             createdAt: DateTime.now(),
             updatedAt: DateTime.now(),
         );
         notifyListeners();
         return;
      }
      
      final metadata = userDoc.data()!;

      final orgId = metadata['organizationId'] ?? 
                    metadata['organization_id'] ?? 
                    metadata['tenantId'] ?? 
                    metadata['tenant_id'];

      // Create local User object from Firestore data
      _currentUser = User(
        id: firebaseUser.uid,
        email: firebaseUser.email ?? '',
        firstName: metadata['first_name'] ?? metadata['firstName'] ?? '',
        lastName: metadata['last_name'] ?? metadata['lastName'] ?? '',
        role: _parseUserRole(metadata['role']),
        status: UserStatus.active, // Default or fetch from profile table
        organizationId: orgId,
        mustChangePassword: metadata['must_change_password'] == true,
        createdAt: firebaseUser.metadata.creationTime ?? DateTime.now(),
        updatedAt: DateTime.now(),
        collegeName: metadata['collegeName'],
        rollNumber: metadata['rollNumber'],
        branch: metadata['branch'],
      );
      
      // Save organization_id to SharedPreferences for immediate availability to SyncEngine
      if (orgId != null) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('organization_id', orgId);
      }
      
      notifyListeners();
      Logger.info('AuthService: User loaded: ${_currentUser?.email}');

    } catch (e, stackTrace) {
      Logger.error('AuthService: Error loading current user', e, stackTrace);
      _currentUser = null;
      notifyListeners();
    }
  }

  UserRole _parseUserRole(String? role) {
    if (role == null) return UserRole.employee;
    try {
      return UserRole.values.firstWhere((e) => e.name.toLowerCase() == role.toLowerCase());
    } catch (_) {
      return UserRole.employee;
    }
  }

  Future<User?> autoLogin() async {
     Logger.info('AuthService: autoLogin called (usually from biometrics)');
     try {
       final session = _firebaseAuth.currentUser;
       if (session != null) {
         await _loadCurrentUser();
         if (_currentUser != null) {
            return _currentUser;
         }
       }
       throw Exception('No active session found. Please log in manually.');
     } catch (e) {
       Logger.error('AuthService: autoLogin failed', e);
       throw Exception('Auto-login failed: ${e.toString()}');
     }
  }

  Future<User?> register(String email, String password, String firstName,
      String lastName, UserRole role, {String? collegeName, String? rollNumber, String? branch, String? companyName, String? inviteCode}) async {
    
    // Validate password strength
    if (!isPasswordStrong(password)) {
      throw Exception('Password does not meet security requirements');
    }

    try {
      final userCredential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email, 
        password: password
      );
      
      if (userCredential.user != null) {
        String? organizationId;
        
        // 1. Create Organization Option
        if (companyName != null && companyName.isNotEmpty) {
           final companyDoc = _firestore.collection('companies').doc();
           organizationId = companyDoc.id;
           await companyDoc.set({
              'name': companyName,
              'created_at': FieldValue.serverTimestamp(),
              'owner_id': userCredential.user!.uid,
              // In a real app, you'd generate a random invite_code here
              'invite_code': companyName.toUpperCase().replaceAll(' ', '') + '123',
           });
           
           // If creating an organization, force role to Admin
           role = UserRole.admin;
        } 
        // 2. Join Organization Option
        else if (inviteCode != null && inviteCode.isNotEmpty) {
           final companyQuery = await _firestore.collection('companies').where('invite_code', isEqualTo: inviteCode).limit(1).get();
           if (companyQuery.docs.isNotEmpty) {
              organizationId = companyQuery.docs.first.id;
              
              // (Deleted assignTenantClaim call here)
           } else {
              // Delete the auth user we just created to avoid orphaned accounts
              await userCredential.user!.delete();
              throw Exception('Invalid invite code');
           }
        }

        // Force token refresh after assignment so custom claim propagates
        await _firebaseAuth.currentUser?.getIdToken(true);

        // Store user extra data in Firestore
        await _firestore.collection('users').doc(userCredential.user!.uid).set({
          'first_name': firstName,
          'last_name': lastName,
          'role': role.name,
          'email': email,
          if (organizationId != null) 'organization_id': organizationId,
          if (collegeName != null) 'collegeName': collegeName,
          if (rollNumber != null) 'rollNumber': rollNumber,
          if (branch != null) 'branch': branch,
          'created_at': FieldValue.serverTimestamp(),
        });
        
        // Create initial Employee record
        try {
          final newEmployee = Employee(
            id: userCredential.user!.uid, // Use UID as primary key for Employee
            userId: userCredential.user!.uid,
            employeeId: 'EMP_${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
            firstName: firstName,
            lastName: lastName,
            email: email,
            dateOfBirth: DateTime(1990, 1, 1),
            gender: 'Not Specified',
            maritalStatus: MaritalStatus.single,
            address: '',
            city: '',
            state: '',
            postalCode: '',
            country: '',
            department: branch ?? 'General',
            designation: role.name,
            joiningDate: DateTime.now(),
            employmentType: EmploymentType.fullTime,
            salary: 0.0,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          );
          
          final employeeService = EmployeeService();
          await employeeService.addEmployee(newEmployee, performedByUserId: userCredential.user!.uid);
          
          // CRITICAL: Also save directly to Firestore with organization_id so the user profile exists on the backend
          final employeeJson = newEmployee.toJson();
          if (organizationId != null) employeeJson['organization_id'] = organizationId;
          await _firestore.collection('employees').doc(newEmployee.id).set(employeeJson);
        } catch (e) {
          Logger.error('AuthService: Failed to create initial employee record', e);
        }
      }
      
      // Try to load user (if auto-signed in)
      await _loadCurrentUser();
      
      return _currentUser;
    } catch (e) {
      Logger.error('AuthService: Registration failed', e);
      if (e is firebase_auth.FirebaseAuthException) {
        throw Exception('Registration failed: ${e.message}');
      }
      if (e.toString().contains('SocketException') || e.toString().contains('Failed host lookup') || e.toString().contains('network_error')) {
        throw Exception('Unable to connect to server. Please check your internet connection.');
      }
      throw Exception('Registration failed: ${e.toString()}');
    }
  }

  Future<User?> login(String email, String password) async {
    Logger.info('AuthService: login called with email: $email');
    
    try {
      await _firebaseAuth.signInWithEmailAndPassword(email: email, password: password);
      
      await _loadCurrentUser();
      
      if (_currentUser == null) {
         Logger.warning('AuthService: Login suceeded but no user loaded');
         throw Exception('Login succeeded but user profile could not be loaded');
      }
      
      return _currentUser;
    } catch (e) {
      Logger.error('AuthService: login failed for email: $email', e);
      // Re-throw with user-friendly message
      if (e is firebase_auth.FirebaseAuthException && (e.code == 'user-not-found' || e.code == 'wrong-password' || e.code == 'invalid-credential')) {
         throw Exception('Invalid email or password');
      }
      if (e.toString().contains('network-request-failed')) {
        throw Exception('Unable to connect to server. Please check your internet connection.');
      }
      throw Exception('Login failed: ${e.toString()}');
    }
  }

  Future<void> logout() async {
    await _firebaseAuth.signOut();
    _currentUser = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('userId');
    notifyListeners();
  }

  Future<bool> authenticateWithBiometrics() async {
    try {
      if (kIsWeb) {
         // Fallback for Web/Unsupported
         return true; // Simulate pass or show custom PIN dialog
      }
      final canCheck = await _localAuth.canCheckBiometrics;
      final isDeviceSupported = await _localAuth.isDeviceSupported();
      if (!canCheck || !isDeviceSupported) return false;
      
      final didAuthenticate = await _localAuth.authenticate(
        localizedReason: 'Please authenticate to proceed',
        options: const AuthenticationOptions(biometricOnly: true),
      );
      return didAuthenticate;
    } catch (e) {
      return false;
    }
  }

  Future<void> updateProfile({
    String? firstName,
    String? lastName,
    String? profilePicture,
    String? phoneNumber,
  }) async {
    // Implement profile update logic using Supabase
    // For now, we mainly rely on local updates or implement full Supabase update
    Logger.warning('AuthService: updateProfile not yet fully implemented for Supabase');
  }

/*
  Future<void> _createEmployeeForUser(User user) async {
    // This should now be handled by Supabase Triggers or Cloud Functions
    // We keep this method stubbed if referenced elsewhere, but logic moves to cloud
  }
*/


}
