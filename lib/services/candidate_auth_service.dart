import 'dart:math' as math;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:hr360/utils/logger.dart';

class CandidateAuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Generate a secure random password
  String _generateSecurePassword() {
    final random = math.Random.secure();
    const chars = 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789!@#\$%^&*()';
    return List.generate(12, (index) => chars[random.nextInt(chars.length)]).join();
  }

  /// Create a Firebase Auth account for a candidate
  /// Returns a map with 'uid' and 'tempPass'
  Future<Map<String, String>> createCandidateAccount({
    required String email,
    required String firstName,
    required String lastName,
    String? organizationId,
  }) async {
    try {
      // 1. Check if user already exists in Firestore (most reliable way to get UID)
      final userQuery = await _firestore.collection('users').where('email', isEqualTo: email).limit(1).get();
      if (userQuery.docs.isNotEmpty) {
          final uid = userQuery.docs.first.id;
          Logger.info('CandidateAuthService: Existing user found in Firestore: $uid');
          return {'uid': uid, 'tempPass': 'EXISTING'};
      }

      // Also check Firebase Auth just in case
      try {
        final existingMethods = await _auth.fetchSignInMethodsForEmail(email);
        if (existingMethods.isNotEmpty) {
           Logger.info('CandidateAuthService: User $email already has an auth account but no Firestore doc');
           // In this rare case, we might need to handle it or just let login fail until recovery
           // For now, return a placeholder if we can't get the UID without being signed in as them
           return {'uid': 'AUTH_EXISTS_NO_DOC', 'tempPass': 'EXISTING'};
        }
      } catch (e) {
        Logger.warning('CandidateAuthService: Could not verify existing methods: $e');
      }

      // 2. Provision new account
      final String generatedPassword = _generateSecurePassword();
      final mainApp = Firebase.app();
      final String appName = 'CandidateProv_${DateTime.now().millisecondsSinceEpoch}';
      
      final secondaryApp = await Firebase.initializeApp(
        name: appName,
        options: mainApp.options,
      );

      try {
        final secondaryAuth = FirebaseAuth.instanceFor(app: secondaryApp);
        final userCredential = await secondaryAuth.createUserWithEmailAndPassword(
          email: email,
          password: generatedPassword,
        );
        
        final uid = userCredential.user!.uid;

        // 3. Create user profile in Firestore
        await _firestore.collection('users').doc(uid).set({
          'first_name': firstName,
          'last_name': lastName,
          'email': email,
          'role': 'CANDIDATE',
          'status': 'active',
          'organization_id': organizationId,
          'must_change_password': true,
          'created_at': FieldValue.serverTimestamp(),
          'updated_at': FieldValue.serverTimestamp(),
        });

        Logger.info('CandidateAuthService: Created Firebase account for $email (UID: $uid)');
        return {'uid': uid, 'tempPass': generatedPassword};
        
      } finally {
        await secondaryApp.delete();
      }
    } catch (e) {
      Logger.error('CandidateAuthService: Failed to create candidate account for $email', e);
      throw Exception('Failed to provision candidate access: ${e.toString()}');
    }
  }

  /// Sync local candidate data to Firestore if needed
  Future<void> syncCandidateProfile(String uid, Map<String, dynamic> data) async {
    try {
       await _firestore.collection('users').doc(uid).set(data, SetOptions(merge: true));
    } catch (e) {
       Logger.error('CandidateAuthService: Profile sync failed', e);
    }
  }
}
