
import 'dart:io';
import 'package:hr360/services/unified_database_service.dart';
import 'package:hr360/utils/logger.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path_provider/path_provider.dart';

class BackupService {
  final UnifiedDatabaseService _db = UnifiedDatabaseService();

  Future<void> createBackup({String? customPath}) async {
    try {
      final dbFolder = await getApplicationDocumentsDirectory();
      final backupFolder = Directory(join(dbFolder.path, 'backups'));
      if (!await backupFolder.exists()) {
        await backupFolder.create(recursive: true);
      }



      final timestmap = DateTime.now().toIso8601String().replaceAll(':', '-');
      final backupPath = customPath ?? join(backupFolder.path, 'hr360_backup_$timestmap.db');

      // Close the database to ensure data integrity
      // Note: In a running app, closing might disrupt other services. 
      // SQFlite allows copying while open but suggests caution.
      // Better approach: use `VACUUM INTO` if supported or copy file directly.
      
      final db = await _db.database;
      // Using SQLite valid syntax to backup into a file
      await db.rawQuery('VACUUM INTO ?', [backupPath]);
      
      Logger.info('Database backup created at $backupPath');
    } catch (e) {
      Logger.error('Backup failed', e);
      rethrow;
    }
  }

  Future<void> restoreBackup(String backupPath) async {
    try {
      final dbPath = await getDatabasesPath();
      final originalPath = join(dbPath, 'app_database.db');
      
      // We must close the current connection
      await _db.close();

      final backupFile = File(backupPath);
      if (!await backupFile.exists()) throw Exception('Backup file not found');

      await backupFile.copy(originalPath);
      
      // Re-initialize 
      // Check if _db can re-open.
      Logger.info('Database restored from $backupPath');
    } catch (e) {
      Logger.error('Restore failed', e);
      rethrow;
    }
  }

  Future<List<FileSystemEntity>> listBackups() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final backupFolder = Directory(join(dbFolder.path, 'backups'));
    if (!await backupFolder.exists()) return [];
    return backupFolder.listSync().where((e) => e.path.endsWith('.db')).toList();
  }
}
