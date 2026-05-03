import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:hr360/models/audit_log.dart';
import 'package:hr360/services/unified_database_service.dart';
import 'package:hr360/utils/logger.dart';
import 'package:uuid/uuid.dart';

class AuditService {
  final UnifiedDatabaseService _dbService = UnifiedDatabaseService();

  Future<void> log(AuditLog log) async {
    if (kIsWeb) return;
    try {
      final db = await _dbService.database;
      await db.insert('audit_logs', log.toJson());
    } catch (e) {
      Logger.error('Failed to write audit log', e);
      // Fail silent in production to not block user actions, but log to file/console
    }
  }

  Future<void> logAction({
    required String userId,
    required String userEmail,
    required AuditAction action,
    required String entityType,
    required String entityId,
    String? description,
    String ipAddress = 'unknown', // Pass from UI/Network layer
  }) async {
    final logEntry = AuditLog(
      id: const Uuid().v4(),
      userId: userId,
      userEmail: userEmail,
      action: action,
      entityType: entityType,
      entityId: entityId,
      description: description,
      ipAddress: ipAddress,
      timestamp: DateTime.now(),
    );
    await log(logEntry);
  }

  Future<List<AuditLog>> getLogs({String? userId, String? entityType, int limit = 100}) async {
    if (kIsWeb) return [];
    final db = await _dbService.database;
    String? where;
    List<dynamic>? args;

    if (userId != null) {
      where = 'userId = ?';
      args = [userId];
    } else if (entityType != null) {
      where = 'entityType = ?';
      args = [entityType];
    }

    final maps = await db.query(
      'audit_logs',
      where: where,
      whereArgs: args,
      orderBy: 'timestamp DESC',
      limit: limit,
    );

    return maps.map((e) => AuditLog.fromJson(e)).toList();
  }
}
