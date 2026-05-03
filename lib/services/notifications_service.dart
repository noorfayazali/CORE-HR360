import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:hr360/services/unified_database_service.dart';
import 'package:hr360/models/notification_model.dart';
import 'package:uuid/uuid.dart';
import 'package:hr360/utils/logger.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class NotificationsService extends ChangeNotifier {
  final UnifiedDatabaseService _dbService = UnifiedDatabaseService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final Uuid _uuid = const Uuid();
  
  List<NotificationModel> _notifications = [];
  List<NotificationModel> get notifications => _notifications;

  int get unreadCount => _notifications.where((n) => !n.isRead).length;

  StreamSubscription<QuerySnapshot>? _subscription;

  Future<void> createNotification({
    required String employeeId,
    required String title,
    required String message,
    String type = 'info',
    String? referenceId,
    String? organizationId,
  }) async {
    final id = _uuid.v4();
    final now = DateTime.now();
    
    final notification = NotificationModel(
      id: id,
      title: title,
      message: message,
      type: type,
      recipientId: employeeId,
      referenceId: referenceId,
      timestamp: now,
      isRead: false,
    );

    try {
      // 1. Save locally if not on web (for offline caching)
      if (!kIsWeb) {
        try {
          final db = await _dbService.database;
          final sqliteData = {
           'id': notification.id,
           'title': notification.title,
           'message': notification.message,
           'type': notification.type,
           'recipientId': notification.recipientId,
           'referenceId': notification.referenceId,
           'timestamp': notification.timestamp.toIso8601String(),
           'isRead': notification.isRead ? 1 : 0,
         };
          await db.insert('notifications', sqliteData);
        } catch (dbErr) {
          Logger.warning('Failed to save notification locally: $dbErr');
        }
      }
      
      // 2. Save directly to Firestore so the recipient can see it in real-time
      final firestoreData = notification.toJson();
      if (organizationId != null) {
          firestoreData['organization_id'] = organizationId;
      }
      firestoreData['createdAt'] = FieldValue.serverTimestamp();
      
      await _firestore.collection('notifications').doc(id).set(firestoreData);
      Logger.info('Created notification for user $employeeId (reference: $referenceId)');
    } catch (e) {
      Logger.error('Error creating notification', e);
    }
  }

  Future<void> listenToNotifications(String userId) async {
    _subscription?.cancel();
    
    _subscription = _firestore
        .collection('notifications')
        .where('employeeId', isEqualTo: userId) // recipientId is serialized to employeeId
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots()
        .listen((snapshot) {
      
      // Map Firestore docs to Notification models
      _notifications = snapshot.docs.map((doc) {
        final data = doc.data();
        if (data['createdAt'] is Timestamp) {
            data['createdAt'] = (data['createdAt'] as Timestamp).toDate().toIso8601String();
        }
        return NotificationModel.fromJson(data);
      }).toList();
      
      notifyListeners();
    }, onError: (error) {
       Logger.error('Error listening to notifications from Firestore', error);
    });
  }

  Future<void> fetchNotifications(String userId) async {
    // Keep this for backward compatibility if any screen calls it directly
    // but the stream handles the actual state update.
    try {
      if (kIsWeb) {
         // Fire one-time fetch from cloud
         final snapshot = await _firestore
            .collection('notifications')
            .where('employeeId', isEqualTo: userId)
            .orderBy('createdAt', descending: true)
            .limit(50)
            .get();
         
         _notifications = snapshot.docs.map((doc) {
            final data = doc.data();
            if (data['createdAt'] is Timestamp) {
                data['createdAt'] = (data['createdAt'] as Timestamp).toDate().toIso8601String();
            }
            return NotificationModel.fromJson(data);
         }).toList();
      } else {
        // Fallback to local
        final db = await _dbService.database;
        final results = await db.query(
          'notifications',
          where: 'employeeId = ?',
          whereArgs: [userId],
          orderBy: 'createdAt DESC',
          limit: 50,
        );
        _notifications = results.map((data) => NotificationModel.fromJson(data)).toList();
      }
      notifyListeners();
    } catch (e) {
      Logger.error('Error fetching notifications', e);
    }
  }

  Future<void> markAsRead(String notificationId) async {
    try {
      // 1. Update local
      if (!kIsWeb) {
        try {
          final db = await _dbService.database;
          await db.update(
            'notifications',
            {'isRead': 1},
            where: 'id = ?',
            whereArgs: [notificationId]
          );
        } catch (dbErr) {
          Logger.warning('Failed to update local notification: $dbErr');
        }
      }
      
      // 2. Update cloud
      await _firestore.collection('notifications').doc(notificationId).update({
         'isRead': true,
         // Depending on how NotificationModel mapped it, we ensure both forms for safety
         'is_read': true 
      });
      
      // Local state is updated via the Stream
    } catch (e) {
      Logger.error('Error marking notification as read', e);
    }
  }

  Future<void> markAllAsRead(String userId) async {
    try {
       // 1. Update local
       if (!kIsWeb) {
           try {
             final db = await _dbService.database;
             await db.update(
              'notifications',
              {'isRead': 1},
              where: 'employeeId = ?',
              whereArgs: [userId]
             );
           } catch (dbErr) {
             Logger.warning('Failed to update local notifications: $dbErr');
           }
       }
       
       // 2. Update cloud
       final batch = _firestore.batch();
       final snapshot = await _firestore.collection('notifications')
          .where('employeeId', isEqualTo: userId)
          .where('isRead', isEqualTo: 0) // SQLite writes 0/1 boolean format usually... wait
          .get(); 
       
       // Because 'isRead' could be stored differently, let's just fetch all unread local state equivalents
       final snapshot2 = await _firestore.collection('notifications')
          .where('employeeId', isEqualTo: userId)
          .where('isRead', isEqualTo: false)
          .get();
       
       for (var doc in snapshot.docs.followedBy(snapshot2.docs)) {
           batch.update(doc.reference, {'isRead': true, 'is_read': true});
       }
       await batch.commit();
       
       // Stream handles updating local state automatically
    } catch (e) {
      Logger.error('Error marking all as read', e);
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
