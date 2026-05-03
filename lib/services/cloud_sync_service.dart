/*
import 'package:connectivity_plus/connectivity_plus.dart';
// import 'package:hr360/services/supabase_service.dart';
import 'package:hr360/services/unified_database_service.dart';
import 'package:hr360/utils/logger.dart';

class CloudSyncService {
  static final CloudSyncService _instance = CloudSyncService._internal();
  factory CloudSyncService() => _instance;
  CloudSyncService._internal();

  // final _supabase = SupabaseService().client;
  final _localDb = UnifiedDatabaseService();

  Future<void> syncAll() async {
    final connectivityResult = await Connectivity().checkConnectivity();
    if (connectivityResult == ConnectivityResult.none) {
      Logger.info('CloudSyncService: No internet connection, skipping sync.');
      return;
    }

    Logger.info('CloudSyncService: Starting full sync...');
    try {
      await _localDb.ensureReady();
      
      await syncEmployees();
      await syncAttendance();
      // Add more sync methods here
      
      Logger.info('CloudSyncService: Full sync completed successfully.');
    } catch (e) {
      Logger.error('CloudSyncService: Sync failed', e);
    }
  }

  Future<void> syncEmployees() async {
    try {
      Logger.info('CloudSyncService: Syncing employees (Firebase not yet fully implemented for sync)');
      // final response = await _supabase.from('employees').select();
      final response = <Map<String, dynamic>>[]; // Placeholder
      
      // Upsert into local DB
      // Note: This assumes local DB schema matches or we map fields
      // Current UnifiedDatabaseService uses specific field names. We need to map.
      
      // Supabase 'employees':
      // id, user_id, employee_id, department, designation, joining_date, salary...
      //
      // Local 'employees':
      // id, userId, employeeId, department, designation...

      for (final remoteRecord in response) {
        // Map snake_case (Supabase) to camelCase (Local) if needed
        // Or simply insert if names match. Inspecting UnifiedDatabaseService, 
        // keys like 'employeeId' are camelCase.
        
        final localRecord = {
          'id': remoteRecord['id'],
          'userId': remoteRecord['user_id'],
          'employeeId': remoteRecord['employee_id'],
          'department': remoteRecord['department'],
          'designation': remoteRecord['designation'],
          'joiningDate': remoteRecord['joining_date'],
          'salary': remoteRecord['salary'],
          'employmentType': remoteRecord['employment_type'],
          // Add other fields...
          'updatedAt': DateTime.now().toIso8601String(), // Mark as locally updated
        };
        
        // We need a method in UnifiedDatabaseService to upsert or check existence
        // For now, let's use insertEmployee but handling conflict might be needed
        // UnifiedDatabaseService doesn't expose raw insert easily without check.
        // We'll trust insertEmployee or add a dedicated upsert method there.
        
        // Simulating upsert by check
        try {
           // This requires UnifiedDatabaseService to have an update/insert logic
           // For MVP, we might just log or skip if exists
           await _localDb.insertEmployee(localRecord);
        } catch (e) {
           // Likely constraint error if exists. Update instead?
           await _localDb.updateEmployee(localRecord['id'], localRecord);
        }
      }
    } catch (e) {
      Logger.error('CloudSyncService: Sync employees failed', e);
    }
  }

  Future<void> syncAttendance() async {
    try {
      Logger.info('CloudSyncService: Syncing attendance (Firebase not yet fully implemented for sync)');
       // final response = await _supabase.from('attendance').select();
       final response = <Map<String, dynamic>>[]; // Placeholder
       
       for (final remoteRecord in response) {
         final localRecord = {
           'id': remoteRecord['id'],
           'employeeId': remoteRecord['employee_id'],
           'date': remoteRecord['date'],
           'checkInTime': remoteRecord['check_in'],
           'checkOutTime': remoteRecord['check_out'],
           'status': remoteRecord['status'],
         };
         
         await _localDb.insertAttendance(localRecord);
         // Ignore errors for duplicates
       }
    } catch (e) {
       Logger.error('CloudSyncService: Sync attendance failed', e);
    }
  }
}
*/
