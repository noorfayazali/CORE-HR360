class ConflictResolver {
  /// Resolves a conflict between a local record and remote record based on version.
  /// Returns the Map representing the winning record.
  Map<String, dynamic> resolve(Map<String, dynamic> local, Map<String, dynamic> remote) {
    int localVersion = local['version'] ?? 1;
    int remoteVersion = remote['version'] ?? 1;

    if (remoteVersion > localVersion) {
      // Remote wins: Overwrite local
      return remote;
    } else {
      // Local wins (or tie): Keep local, increment version to ensure remote updates
      // Note: we'll push this back to Firestore in the next Push Sync.
      Map<String, dynamic> resolvedLocal = Map<String, dynamic>.from(local);
      resolvedLocal['sync_status'] = 'PENDING';
      
      // If version tie, force local to win by incrementing
      if (remoteVersion == localVersion) {
         resolvedLocal['version'] = localVersion + 1;
         resolvedLocal['updated_at'] = DateTime.now().toUtc().toIso8601String();
      }
      return resolvedLocal;
    }
  }
}
