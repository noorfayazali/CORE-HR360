import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:hr360/utils/logger.dart';
import 'package:hr360/services/reports_service.dart';
import 'package:hr360/services/video_interview_service.dart';
import 'package:hr360/services/payroll_service.dart';
import 'package:hr360/services/attendance_service.dart';
import 'package:hr360/services/database_initialization_service.dart';
import 'package:hr360/services/auth_service.dart';
import 'package:hr360/services/security_service.dart';

class ServiceInitializer {
  final Map<String, bool> _serviceStatus = {};
  final DatabaseInitializationService _dbInitService = DatabaseInitializationService();

  Future<void> initializeAllServices() async {
    Logger.info('ServiceInitializer: Starting initialization sequence...');

    if (kIsWeb) {
      // Web platform - skip database initialization and use web-safe auth
      Logger.info('ServiceInitializer: Web platform detected, initializing AuthService for web...');
      try {
        await AuthService().initialize();
        _serviceStatus['AuthService'] = true;
        Logger.info('ServiceInitializer: AuthService initialized successfully for web');
      } catch (e) {
        _serviceStatus['AuthService'] = false;
        Logger.error('ServiceInitializer: AuthService web initialization failed', e);
        // Continue with limited functionality
      }
    } else {
      // Non-web platforms - initialize centralized database service
      try {
        Logger.info('ServiceInitializer: Initializing DatabaseInitializationService...');
        await _dbInitService.initializeAll();
        _serviceStatus['DatabaseInitializationService'] = true;
        Logger.info('ServiceInitializer: DatabaseInitializationService initialized successfully');

        // Initialize AuthService with the SQLite service
        Logger.info('ServiceInitializer: Initializing AuthService...');
        await AuthService().initializeWithDatabase(_dbInitService.sqlite);
        _serviceStatus['AuthService'] = true;
        Logger.info('ServiceInitializer: AuthService initialized successfully');
      } catch (e) {
        _serviceStatus['DatabaseInitializationService'] = false;
        Logger.error('ServiceInitializer: Database/Auth initialization failed', e);
        rethrow; // Re-throw to prevent app from continuing with broken database
      }
    }

    // Initialize business services that have initialize() method
    final businessServicesWithInit = [
      {'name': 'ReportsService', 'service': ReportsService()},
      {'name': 'VideoInterviewService', 'service': VideoInterviewService()},
      {'name': 'PayrollService', 'service': PayrollService()},
      {'name': 'AttendanceService', 'service': AttendanceService()},
      {'name': 'SecurityService', 'service': SecurityService()},
    ];

    for (final serviceMap in businessServicesWithInit) {
      final serviceName = serviceMap['name'] as String;
      final service = serviceMap['service'];
      try {
        Logger.info('ServiceInitializer: Initializing $serviceName...');
        if (service is ReportsService) {
          await service.initialize();
        } else if (service is VideoInterviewService) {
          await service.initialize();
        } else if (service is PayrollService) {
          await service.initialize();
        } else if (service is AttendanceService) {
          await service.initialize();
        } else if (service is SecurityService) {
          await service.initialize();
        }
        _serviceStatus[serviceName] = true;
        Logger.info('ServiceInitializer: $serviceName initialized successfully');
      } catch (e) {
        _serviceStatus[serviceName] = false;
        Logger.warning('ServiceInitializer: $serviceName initialization failed: $e');
      }
    }
    Logger.info('ServiceInitializer: All services initialization sequence finished.');
  }

  /// Get the database initialization service instance
  DatabaseInitializationService get databaseService => _dbInitService;
}
