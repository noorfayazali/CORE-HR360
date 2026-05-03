

import 'package:hr360/services/unified_database_service.dart';
import 'package:hr360/services/backup_service.dart';
import 'package:sqflite/sqflite.dart';

class SystemHealthService {
  final UnifiedDatabaseService _dbService = UnifiedDatabaseService();
  final BackupService _backupService = BackupService();

  Future<Map<String, dynamic>> getSystemHealth() async {
    final health = <String, dynamic>{
      'status': 'Healthy', // Healthy, Degraded, Critical
      'checks': <String, dynamic>{}, // Provide default empty map
      'timestamp': DateTime.now().toIso8601String(),
    };

    // 1. Database Connectivity & Size
    try {
      final db = await _dbService.database;
      final result = await db.rawQuery('PRAGMA page_count;');
      final pageCount = Sqflite.firstIntValue(result) ?? 0;
      final result2 = await db.rawQuery('PRAGMA page_size;');
      final pageSize = Sqflite.firstIntValue(result2) ?? 0;
      final sizeBytes = pageCount * pageSize;
      
      health['checks']['database'] = {
        'status': 'OK',
        'sizeBytes': sizeBytes,
        'sizeMB': (sizeBytes / (1024 * 1024)).toStringAsFixed(2),
        'version': await db.getVersion(),
      };
    } catch (e) {
      health['status'] = 'Degraded';
      health['checks']['database'] = {'status': 'Error', 'error': e.toString()};
    }

    // 2. Backup Status
    try {
      final backups = await _backupService.listBackups();
      if (backups.isEmpty) {
        health['checks']['backup'] = {'status': 'Warning', 'message': 'No backups found'};
      } else {
        // Sort by date modified (descending)
        backups.sort((a, b) => b.statSync().modified.compareTo(a.statSync().modified));
        // final lastBackup = backups.first;
        final lastMod = backups.first.statSync().modified;
        
        final daysSince = DateTime.now().difference(lastMod).inDays;
        
        health['checks']['backup'] = {
          'status': daysSince > 7 ? 'Warning' : 'OK',
          'lastBackup': lastMod.toIso8601String(),
          'totalBackups': backups.length,
        };
      }
    } catch (e) {
      // Don't downgrade overall status just for backup listing error unless critical
      health['checks']['backup'] = {'status': 'Error', 'error': e.toString()};
    }

    // 3. Disk Space (Mock - requires platform specific plugin usually)
    health['checks']['disk'] = {
      'status': 'OK',
      'message': 'Disk check requires platform channel',
      'freeSpace': 'Checking...', 
    };

    int healthScore = 100;

    // Database Status Check
    if (health['checks']['database']['status'] == 'Error') {
      healthScore -= 50;
      health['status'] = 'Critical';
    }

    // Backup Status Check
    if (health['checks']['backup']['status'] == 'Warning') {
      healthScore -= 30;
      if (health['status'] != 'Critical') {
        health['status'] = 'Warning';
      }
    } else if (health['checks']['backup']['status'] == 'Error') {
      healthScore -= 40;
      if (health['status'] != 'Critical') {
        health['status'] = 'Degraded';
      }
    }

    // Disk Status Check
    if (health['checks']['disk']['status'] == 'Warning') {
      healthScore -= 20;
      if (health['status'] == 'Healthy') {
        health['status'] = 'Warning';
      }
    }

    health['score'] = healthScore;

    return health;
  }
}
