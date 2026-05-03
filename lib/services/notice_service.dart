import 'package:hr360/services/unified_database_service.dart';
import 'package:hr360/services/notifications_service.dart';
import 'package:uuid/uuid.dart';
import 'package:hr360/models/notice.dart';
import 'package:hr360/utils/logger.dart';
import 'package:hr360/models/user.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:sqflite/sqflite.dart' as sqflite;

class NoticeService {
  final UnifiedDatabaseService _dbService = UnifiedDatabaseService();
  final NotificationsService _notificationService = NotificationsService(); // Helper instance
  final Uuid _uuid = const Uuid();

  // Modified sendNotice to explicitly support organizationId and recipientType
  Future<bool> sendNotice({
    required String title,
    required String message,
    required String senderId,
    String? organizationId,
    String? recipientType,
    String? recipientId,
    String type = 'info',
  }) async {
    final now = DateTime.now();
    final notice = Notice(
      id: _uuid.v4(),
      title: title,
      message: message,
      type: type,
      senderId: senderId,
      organizationId: organizationId,
      recipientType: recipientType ?? 'all',
      recipientId: recipientId,
      postedDate: now,
      isRead: false,
    );
    
    return await createNotice(notice);
  }

  Future<bool> createNotice(Notice notice) async {
    try {
      final db = await _dbService.database;
      final data = notice.toJson();
      data.remove('expiryDate');

      if (!kIsWeb) {
        try {
          await db.insert('notices', data);
        } catch (dbErr) {
          Logger.warning('Failed to save notice locally: $dbErr');
        }
      }

      // Sync to Firestore
      try {
        final firestoreData = notice.toJson();
        if (notice.organizationId != null) {
          firestoreData['organization_id'] = notice.organizationId;
        }
        firestoreData['createdAt'] = FieldValue.serverTimestamp();
        await FirebaseFirestore.instance.collection('notices').doc(notice.id).set(firestoreData);
      } catch (fsErr) {
        Logger.error('Failed to save notice to Firestore', fsErr);
      }

      // Trigger Notifications for recipients
      if (notice.recipientId != null) {
         await _notificationService.createNotification(
           employeeId: notice.recipientId!,
           title: 'New Notice: ${notice.title}',
           message: notice.message.length > 50 ? '${notice.message.substring(0, 50)}...' : notice.message,
           type: 'notice',
           referenceId: notice.id,
         );
      }
      
      return true;
    } catch (e) {
      Logger.error('Error creating notice', e);
      return false; 
    }
  }

  // employees see notices where organization_id = user.organizationId AND (recipient_type = all OR recipient_id = user.id)
  Future<List<Notice>> getNotices(User user) async {
    try {
      if (kIsWeb) {
        // Direct Firestore query
        Query query = FirebaseFirestore.instance.collection('notices')
            .where('organization_id', isEqualTo: user.organizationId);
            
        final snapshot = await query.get();
        return snapshot.docs.map((doc) {
          final data = doc.data() as Map<String, dynamic>;
          if (data['createdAt'] is Timestamp) {
            data['createdAt'] = (data['createdAt'] as Timestamp).toDate().toIso8601String();
          }
          return Notice.fromJson(data);
        }).where((n) => n.recipientType == 'all' || n.recipientId == user.id).toList()
          ..sort((a, b) => b.postedDate.compareTo(a.postedDate));
      }

      // Sync from cloud and read local
      try {
        Query query = FirebaseFirestore.instance.collection('notices')
            .where('organization_id', isEqualTo: user.organizationId);
        final snapshot = await query.get();
        final db = await _dbService.database;
        
        for (var doc in snapshot.docs) {
          final data = doc.data() as Map<String, dynamic>;
          if (data['createdAt'] is Timestamp) {
            data['createdAt'] = (data['createdAt'] as Timestamp).toDate().toIso8601String();
          }
          final n = Notice.fromJson(data);
          final sqliteData = n.toJson();
          sqliteData.remove('expiryDate');
          await db.insert('notices', sqliteData, conflictAlgorithm: sqflite.ConflictAlgorithm.replace);
        }
      } catch (syncErr) {
        Logger.warning('Failed to sync notices from cloud: $syncErr');
      }

      String orgWhere = user.organizationId == null ? 'organization_id IS NULL' : 'organization_id = ?';
      List<Object> args = user.organizationId == null 
          ? ['all', user.id] 
          : [user.organizationId!, 'all', user.id];

      final db = await _dbService.database;
      final results = await db.query(
        'notices',
        where: '$orgWhere AND (recipient_type = ? OR recipient_id = ?)',
        whereArgs: args,
        orderBy: 'createdAt DESC',
      );
      
      return results.map((data) => Notice.fromJson(data)).toList();
    } catch (e) {
      Logger.error('Error fetching notices', e);
      return [];
    }
  }

  Future<void> markAsRead(String noticeId) async {
     // No-op for now as read status is per user-notice mapping
  }
}
