/// Cloud provider configuration for HR360 system
enum CloudProvider {
  firebase,
  supabase,
}

/// Cloud configuration settings
class CloudConfig {
  static const CloudProvider defaultProvider = CloudProvider.firebase;

  // Firebase configuration
  static const String firebaseApiKey = 'AIzaSyAAgfJ2Dw_b_OhIioyXAw4a1Jx8KIJRHZc';
  static const String firebaseAuthDomain = 'core-hr360.firebaseapp.com';
  static const String firebaseProjectId = 'core-hr360';
  static const String firebaseStorageBucket = 'core-hr360.firebasestorage.app';
  static const String firebaseMessagingSenderId = '602837733730';
  static const String firebaseAppId = '1:602837733730:web:f262ccc302da4503075c3b';

  // Supabase configuration
  static const String supabaseUrl = 'https://nbvmafjahasfkkgegaqc.supabase.co';
  static const String supabaseAnonKey = 'sb_publishable_iANW9UBXinloYMZOphOKdQ_q_YCPnqL';

  /// Get current cloud provider (can be made configurable later)
  static CloudProvider get currentProvider => defaultProvider;

  /// Check if using Firebase
  static bool get isFirebase => currentProvider == CloudProvider.firebase;

  /// Check if using Supabase
  static bool get isSupabase => currentProvider == CloudProvider.supabase;
}

/// Database collection/table names
class CloudCollections {
  static const String users = 'users';
  static const String employees = 'employees';
  static const String attendance = 'attendance';
  static const String leaves = 'leaves';
  static const String payroll = 'payroll';
  static const String documents = 'documents';
  static const String chatbot = 'chatbot';
  static const String notifications = 'notifications';
  static const String analytics = 'analytics';
}

/// Sync configuration
class SyncConfig {
  /// Maximum batch size for sync operations
  static const int maxBatchSize = 100;

  /// Sync interval in minutes
  static const int syncIntervalMinutes = 15;

  /// Conflict resolution strategy
  static const ConflictResolutionStrategy conflictStrategy =
      ConflictResolutionStrategy.lastWriteWins;

  /// Enable background sync
  static const bool enableBackgroundSync = true;

  /// Enable real-time sync
  static const bool enableRealtimeSync = true;
}

/// Conflict resolution strategies
enum ConflictResolutionStrategy {
  lastWriteWins,
  manualResolution,
  clientWins,
  serverWins,
}

/// Data access roles
enum UserRole {
  admin,
  hr,
  manager,
  employee,
}

/// Data sensitivity levels
enum DataSensitivity {
  public,     // Cached offline
  internal,   // Cached offline
  sensitive,  // Online only
  restricted, // Role-based access
}
