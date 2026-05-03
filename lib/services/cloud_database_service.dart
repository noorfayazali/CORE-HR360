import 'package:hr360/utils/logger.dart';

abstract class CloudDatabaseService {
  Future<void> initialize();
  Future<void> dispose();
  Future<void> close();
  
  // Minimal set of methods likely used by legacy code if referenced directly, 
  // though we removed most references. Abstract methods need to be here if 
  // the type is used.
  
  factory CloudDatabaseService.create() {
    return OfflineCloudDatabaseService();
  }
}

class OfflineCloudDatabaseService implements CloudDatabaseService {
  // Dummy implementation that does nothing but logs warnings if called.
  // This ensures no Firebase/Supabase connection is ever attempted.
  
  @override
  dynamic noSuchMethod(Invocation invocation) {
    Logger.warning('OfflineCloudDatabaseService: Call to ${invocation.memberName} ignored.');
    return super.noSuchMethod(invocation);
  }

  @override
  Future<void> initialize() async {}
  
  @override
  Future<void> dispose() async {}
  
  @override
  Future<void> close() async {}
}
