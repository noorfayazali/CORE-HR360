/*
import 'package:supabase_flutter/supabase_flutter.dart';
import '../utils/logger.dart';
import 'supabase_service.dart';

class SupabaseAuthService {
  static final SupabaseAuthService _instance = SupabaseAuthService._internal();
  factory SupabaseAuthService() => _instance;
  SupabaseAuthService._internal();

  SupabaseClient get _client => SupabaseService().client;

  /// Sign Up with Email and Password
  Future<AuthResponse> signUp({
    required String email,
    required String password,
    required Map<String, dynamic> data,
  }) async {
    try {
      final response = await _client.auth.signUp(
        email: email,
        password: password,
        data: data, // Stores first_name, last_name, role in user_metadata
      );
      Logger.info('Supabase Sign Up Successful: ${response.user?.email}');
      return response;
    } catch (e) {
      Logger.error('Supabase Sign Up Failed', e);
      rethrow;
    }
  }

  /// Sign In with Email and Password
  Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _client.auth.signInWithPassword(
        email: email,
        password: password,
      );
      Logger.info('Supabase Sign In Successful: ${response.user?.email}');
      return response;
    } catch (e) {
      Logger.error('Supabase Sign In Failed', e);
      rethrow;
    }
  }

  /// Sign Out
  Future<void> signOut() async {
    try {
      await _client.auth.signOut();
      Logger.info('Supabase Sign Out Successful');
    } catch (e) {
      Logger.error('Supabase Sign Out Failed', e);
      rethrow;
    }
  }

  /// Get Current User
  User? get currentUser => _client.auth.currentUser;

  /// Get User Session
  Session? get currentSession => _client.auth.currentSession;
  
  /// Listen to Auth State Changes
  Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;
}
*/
