
import 'package:hr360/services/unified_database_service.dart';
import 'package:hr360/services/security_service.dart';
import 'package:hr360/services/leaves_service.dart';
import 'package:hr360/services/attendance_service.dart';
import 'package:hr360/utils/logger.dart';

class AppInitializer {
  static Future<void> initializeApp() async {
    try {
      Logger.info('Starting App Initialization...');

      // 1. Database & Seeding
      final dbService = UnifiedDatabaseService();
      await dbService.database; // Forces open & upgrade
      await dbService.integrityCheckAndSeed();

      // 2. Security Service
      await SecurityService().initialize();

      // 3. Other Services 
      // (Most services lazy-load DB, but explicit init is good for crucial ones)
      await LeavesService().initialize();
      await AttendanceService().initialize();
      
      Logger.info('App Initialization Completed Successfully.');
    } catch (e) {
      Logger.error('App Initialization Failed', e);
      // In production, might want to show a fatal error screen here
    }
  }
}
