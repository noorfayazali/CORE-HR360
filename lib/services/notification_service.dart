import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:hr360/services/unified_database_service.dart';
import 'package:hr360/utils/logger.dart';
import 'package:uuid/uuid.dart';

class NotificationService {
  final UnifiedDatabaseService _dbService = UnifiedDatabaseService();

  Future<void> sendNotification({
    required String recipientId,
    required String title,
    required String message,
    required String type, // 'Info', 'Alert', 'ActionRequired'
    String? referenceId, // Linked entity ID (e.g. Leave ID)
  }) async {
    if (kIsWeb) return;
    try {
      final db = await _dbService.database;
      await db.insert('notifications', {
        'id': const Uuid().v4(),
        'recipientId': recipientId,
        'title': title,
        'message': message,
        'type': type,
        'referenceId': referenceId,
        'timestamp': DateTime.now().toIso8601String(),
        'isRead': 0,
      });
      // Removed: launch Url Email Client using mailto:
      
      Logger.info('Notification sent to $recipientId: $title');
    } catch (e) {
      Logger.error('Error sending notification', e);
    }
  }

  Future<List<Map<String, dynamic>>> getNotifications(String userId) async {
    if (kIsWeb) return [];
    final db = await _dbService.database;
    return await db.query(
      'notifications',
      where: 'recipientId = ?',
      whereArgs: [userId],
      orderBy: 'timestamp DESC',
    );
  }

  Future<void> markAsRead(String notificationId) async {
    if (kIsWeb) return;
    final db = await _dbService.database;
    await db.update(
      'notifications',
      {'isRead': 1},
      where: 'id = ?',
      whereArgs: [notificationId],
    );
  }

}
