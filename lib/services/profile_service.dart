import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:hr360/models/user.dart';
import 'package:hr360/utils/logger.dart';
import 'package:hr360/services/unified_database_service.dart';
import 'package:sqflite/sqflite.dart';

class ProfileService extends ChangeNotifier {
  User? _currentUserProfile;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final firebase_auth.FirebaseAuth _auth = firebase_auth.FirebaseAuth.instance;
  final UnifiedDatabaseService _localDbService = UnifiedDatabaseService();

  User? get currentUserProfile => _currentUserProfile;

  Future<User?> getCurrentUserProfile() async {
    try {
      final firebaseUser = _auth.currentUser;
      if (firebaseUser == null) {
        return null;
      }

      final doc = await _firestore.collection('users').doc(firebaseUser.uid).get();
      if (doc.exists && doc.data() != null) {
        final data = doc.data()!;
        
        // Ensure tenant isolation check
        final tokenResult = await firebaseUser.getIdTokenResult();
        final tokenTenantId = tokenResult.claims?['organization_id'];
        
        if (tokenTenantId != null && data['organization_id'] != null && tokenTenantId != data['organization_id']) {
           Logger.error('SECURITY: Tenant ID mismatch. Token: $tokenTenantId, Doc: ${data['organization_id']}');
           throw Exception('Unauthorized local access. Tenant mismatch.');
        }

        final user = User(
          id: firebaseUser.uid,
          email: firebaseUser.email ?? '',
          firstName: data['first_name'] ?? data['firstName'] ?? '',
          lastName: data['last_name'] ?? data['lastName'] ?? '',
          role: _parseRole(data['role']),
          status: UserStatus.active,
          organizationId: data['organization_id'],
          phoneNumber: data['phone'] ?? data['phoneNumber'],
          createdAt: data['created_at'] != null 
              ? (data['created_at'] as Timestamp).toDate()
              : DateTime.now(),
          updatedAt: data['updated_at'] != null 
              ? (data['updated_at'] as Timestamp).toDate()
              : DateTime.now(),
        );

        _currentUserProfile = user;
        notifyListeners();
        
        // Cache locally for offline access
        try {
           final db = await _localDbService.database;
           await db.insert('users', {
              'id': user.id,
              'email': user.email,
              'first_name': user.firstName,
              'last_name': user.lastName,
              'role': user.role.name,
              'status': user.status.name,
              'phone': user.phoneNumber,
              'organization_id': user.organizationId,
              'created_at': user.createdAt.toIso8601String(),
              'updated_at': user.updatedAt.toIso8601String(),
              'sync_status': 'SYNCED'
           }, conflictAlgorithm: ConflictAlgorithm.replace);
        } catch (dbError) {
           Logger.warning('ProfileService: Could not cache user to local DB: $dbError');
        }
        
        return user;
      }
      return null;
    } catch (e) {
      Logger.error('Error fetching user profile from network, attempting local cache', e);
      return _loadFromLocalDb();
    }
  }

  Future<User?> _loadFromLocalDb() async {
    try {
      final firebaseUser = _auth.currentUser;
      if (firebaseUser == null) return null;
      
      final db = await _localDbService.database;
      final results = await db.query('users', where: 'id = ?', whereArgs: [firebaseUser.uid], limit: 1);
      
      if (results.isNotEmpty) {
         final data = results.first;
         final user = User(
            id: data['id'] as String,
            email: data['email'] as String,
            firstName: data['first_name'] as String? ?? '',
            lastName: data['last_name'] as String? ?? '',
            role: _parseRole(data['role'] as String?),
            status: UserStatus.active,
            organizationId: data['organization_id'] as String?,
            phoneNumber: data['phone'] as String?,
            createdAt: data['created_at'] != null ? DateTime.parse(data['created_at'] as String) : DateTime.now(),
            updatedAt: data['updated_at'] != null ? DateTime.parse(data['updated_at'] as String) : DateTime.now(),
         );
         _currentUserProfile = user;
         notifyListeners();
         return user;
      }
      return null;
    } catch (e) {
       Logger.error('Error loading fallback user profile from local db', e);
       return null;
    }
  }

  Future<bool> updateProfile({
    required String firstName,
    required String lastName,
    required String phone,
  }) async {
    try {
      final firebaseUser = _auth.currentUser;
      if (firebaseUser == null) return false;

      // 1. Update FirebaseAuth Display Name
      await firebaseUser.updateDisplayName('$firstName $lastName');

      // 2. Update Firestore users collection
      await _firestore.collection('users').doc(firebaseUser.uid).update({
        'first_name': firstName,
        'last_name': lastName,
        'phone': phone,
        'updated_at': FieldValue.serverTimestamp(),
        // Note: We deliberately do NOT update organization_id or role here for safety.
      });

      // Update local state if successful
      if (_currentUserProfile != null) {
        _currentUserProfile = _currentUserProfile!.copyWith(
          firstName: firstName,
          lastName: lastName,
          phoneNumber: phone,
          updatedAt: DateTime.now(),
        );
        notifyListeners();
        
        // Update local database cache
        try {
           final db = await _localDbService.database;
           await db.update('users', {
              'first_name': firstName,
              'last_name': lastName,
              'phone': phone,
              'updated_at': DateTime.now().toIso8601String(),
              'sync_status': 'SYNCED' // or PENDING if network failed and we used offline fallback logic in the future
           }, where: 'id = ?', whereArgs: [firebaseUser.uid]);
        } catch (dbError) {
           Logger.warning('ProfileService: Failed to update local DB cache: $dbError');
        }
      }
      
      return true;
    } catch (e) {
      Logger.error('Error updating user profile', e);
      return false;
    }
  }

  UserRole _parseRole(String? roleStr) {
    if (roleStr == null) return UserRole.employee;
    final lower = roleStr.toLowerCase();
    return UserRole.values.firstWhere(
      (e) => e.name.toLowerCase() == lower,
      orElse: () => UserRole.employee,
    );
  }
}
