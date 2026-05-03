/*
import 'package:supabase_flutter/supabase_flutter.dart';
import '../utils/logger.dart';

class SupabaseService {
  static final SupabaseService _instance = SupabaseService._internal();
  factory SupabaseService() => _instance;
  SupabaseService._internal();

  SupabaseClient get client => Supabase.instance.client;

  /// Initialize Supabase
  /// This should be called in main.dart before runApp
  static Future<void> initialize({required String url, required String anonKey}) async {
    await Supabase.initialize(
      url: url,
      anonKey: anonKey,
    );
    Logger.info('Supabase initialized successfully');
  }

  /// Get the current authenticated user
  User? get currentUser => client.auth.currentUser;

  /// Sign out
  Future<void> signOut() async {
    await client.auth.signOut();
  }
}
*/
