import 'dart:async';
import 'package:hr360/services/unified_database_service.dart';
import 'package:hr360/services/cloud_database_service.dart';
import 'package:hr360/utils/logger.dart';

/// Centralized Database Initialization Service
/// Ensures SQLite initializes first (offline-first), then cloud DB after authentication
class DatabaseInitializationService {
  static final DatabaseInitializationService _instance =
      DatabaseInitializationService._internal();
  factory DatabaseInitializationService() => _instance;
  DatabaseInitializationService._internal();

  final UnifiedDatabaseService _sqliteService = UnifiedDatabaseService();
  CloudDatabaseService? _cloudService;

  bool _isInitialized = false;
  bool _sqliteReady = false;
  bool _cloudReady = false;
  Completer<void>? _initCompleter;

  /// Check if database initialization is complete
  bool get isInitialized => _isInitialized;

  /// Check if SQLite is ready
  bool get isSqliteReady => _sqliteReady;

  /// Check if cloud DB is ready
  bool get isCloudReady => _cloudReady;

  /// Initialize all databases with proper sequencing
  Future<void> initializeAll() async {
    if (_isInitialized) return;

    if (_initCompleter != null) {
      Logger.info('Database initialization already in progress, waiting...');
      return _initCompleter!.future;
    }

    _initCompleter = Completer<void>();
    Logger.info('Starting centralized database initialization...');

    try {
      // Phase 1: Initialize SQLite first (offline-first)
      await _initializeSqlite();
      _sqliteReady = true;
      Logger.info('SQLite initialization completed successfully');

      // Phase 2: Cloud DB initialization is deferred until authentication
      Logger.info('Cloud DB initialization deferred until authentication');

      _isInitialized = true;
      _initCompleter!.complete();
      Logger.info('Database initialization sequence completed');

    } catch (e, stackTrace) {
      Logger.error('Database initialization failed', e, stackTrace);
      _initCompleter!.completeError(e);
      _initCompleter = null;
      rethrow;
    }
  }

  /// Initialize SQLite database
  Future<void> _initializeSqlite() async {
    Logger.info('Initializing SQLite database...');
    await _sqliteService.initialize();
    Logger.info('SQLite database ready');
  }

  /// Initialize cloud database (called after authentication)
  Future<void> initializeCloud({required String userId, required String token}) async {
    if (_cloudReady) return;

    try {
      Logger.info('Creating cloud database service...');
      _cloudService = CloudDatabaseService.create();
      _cloudReady = true;
      Logger.info('Cloud database service created successfully');
    } catch (e) {
      Logger.warning('Cloud database service creation failed, continuing offline: $e');
      // Don't rethrow - allow app to continue in offline mode
    }
  }

  /// Get SQLite service instance
  UnifiedDatabaseService get sqlite => _sqliteService;

  /// Get cloud service instance (creates if needed)
  CloudDatabaseService get cloud {
    _cloudService ??= CloudDatabaseService.create();
    return _cloudService!;
  }

  /// Ensure SQLite is ready before access
  Future<UnifiedDatabaseService> ensureSqliteReady() async {
    if (!_sqliteReady) {
      await initializeAll();
    }
    return _sqliteService;
  }

  /// Safe database access with fallback
  Future<T> executeWithFallback<T>({
    required Future<T> Function(UnifiedDatabaseService) sqliteOperation,
    Future<T> Function(CloudDatabaseService)? cloudOperation,
    required T fallbackValue,
  }) async {
    try {
      final db = await ensureSqliteReady();
      return await sqliteOperation(db);
    } catch (e) {
      Logger.warning('SQLite operation failed, attempting cloud fallback: $e');

      if (cloudOperation != null && _cloudReady) {
        try {
          return await cloudOperation(cloud);
        } catch (cloudError) {
          Logger.error('Cloud fallback also failed: $cloudError');
        }
      }

      Logger.info('Returning fallback value: $fallbackValue');
      return fallbackValue;
    }
  }

  /// Close all database connections
  Future<void> close() async {
    try {
      await _sqliteService.close();
      await _cloudService?.close();
      _isInitialized = false;
      _sqliteReady = false;
      _cloudReady = false;
      Logger.info('All databases closed successfully');
    } catch (e) {
      Logger.error('Error closing databases', e);
    }
  }
}
