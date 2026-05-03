import 'package:hr360/services/backend_debug_service.dart';
import 'package:hr360/utils/logger.dart';

/// Example usage of the BackendDebugService
class BackendDebugServiceExample {
  final BackendDebugService _debugService = BackendDebugService();

  /// Run comprehensive backend configuration checks
  Future<void> runDebugChecks() async {
    Logger.info('Starting backend configuration debug checks...');
    
    try {
      // Run all configuration checks
      final results = await _debugService.checkAllBackendConfigurations();
      
      // Print comprehensive report to console
      _debugService.printDebugReport(results);
      
      // Get quick status summary
      final status = _debugService.getQuickStatus(results);
      Logger.info('\n=== QUICK STATUS SUMMARY ===');
      status.forEach((key, value) {
        Logger.info('$key: ${value ? '✅' : '❌'}');
      });
      
      if (status['overall_ok']!) {
        Logger.info('\n🎉 All backend configurations are OK!');
      } else {
        Logger.warning('\n⚠️  Some backend configurations have issues. Check the detailed report above.');
      }
      
    } catch (e) {
      Logger.error('Error running debug checks: $e');
    }
  }

  /// Check specific backend configuration
  Future<void> checkSpecificBackend(String backendType) async {
    Logger.info('Checking $backendType configuration...');
    
    Map<String, dynamic> results;
    
    switch (backendType.toLowerCase()) {
      case 'firebase':
        results = await _debugService.checkFirebaseConfiguration();
        break;
      case 'supabase':
        results = await _debugService.checkSupabaseConfiguration();
        break;
      case 'custom_api':
        results = await _debugService.checkCustomApiConfiguration();
        break;
      case 'network':
        results = await _debugService.checkNetworkConnectivity();
        break;
      default:
        Logger.warning('Unknown backend type: $backendType');
        return;
    }
    
      _debugService.printDebugReport({backendType: results});
  }
}

/// Quick test function
void testBackendDebugService() async {
  final example = BackendDebugServiceExample();
  await example.runDebugChecks();
  
  // Uncomment to test specific backends
  // await example.checkSpecificBackend('firebase');
  // await example.checkSpecificBackend('supabase');
  // await example.checkSpecificBackend('custom_api');
  // await example.checkSpecificBackend('network');
}
