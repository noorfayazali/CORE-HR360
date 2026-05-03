import 'package:hr360/models/message.dart';
import 'package:hr360/services/unified_database_service.dart';
import 'package:hr360/services/notifications_service.dart';
import 'package:hr360/utils/logger.dart';
import 'package:uuid/uuid.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:sqflite/sqflite.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

class MessageService {
  final UnifiedDatabaseService _dbService = UnifiedDatabaseService();
  final NotificationsService _notificationService = NotificationsService();
  final Uuid _uuid = const Uuid();

  // Send a direct message
  Future<bool> sendMessage({
    required String senderId,
    required String senderName,
    required String recipientId,
    required String content,
    String? organizationId, // Added parameter
  }) async {
    final now = DateTime.now();
    final message = Message(
      id: _uuid.v4(),
      senderId: senderId,
      recipientId: recipientId,
      senderName: senderName,
      content: content,
      timestamp: now,
      isRead: false,
    );

    try {
      if (!kIsWeb) {
        try {
          final db = await _dbService.database;
          await db.insert('messages', message.toJson());
        } catch (dbError) {
          Logger.warning('Failed to save message to local DB: $dbError');
          // Proceed to save to cloud even if local DB fails
        }
      }
      
      // Save to Firestore to trigger push notification cloud function and sync to other clients
      try {
        await FirebaseFirestore.instance.collection('messages').doc(message.id).set({
          'sender_id': senderId,
          'sender_name': senderName,
          'receiver_id': recipientId,
          'title': 'New Message from $senderName',
          'body': content,
          'type': 'message',
          'is_read': false,
          'created_at': FieldValue.serverTimestamp(),
          if (organizationId != null) 'organization_id': organizationId, // Fix for Tenant Isolation
        });
      } catch (e) {
        Logger.error('Failed to save message to Firestore for push notification', e);
        return false; // Crucial: fail the message send if cloud sync fails
      }

      // Trigger Notification
      await _notificationService.createNotification(
        employeeId: recipientId,
        title: 'New Message from $senderName',
        message: content.length > 50 ? '${content.substring(0, 50)}...' : content,
        type: 'message',
        referenceId: message.id,
      );

      return true;
    } catch (e) {
      Logger.error('Error sending message', e);
      return false;
    }
  }

  // Try syncing from cloud before reading local DB
  Future<void> _syncMessagesFromCloud(String userId, {String? organizationId}) async {
    try {
       // Fetch messages where user is receiver
       Query incomingQuery = FirebaseFirestore.instance.collection('messages').where('receiver_id', isEqualTo: userId);
       if (organizationId != null) {
           incomingQuery = incomingQuery.where('organization_id', isEqualTo: organizationId);
       }
       final incomingDocs = await incomingQuery.get();
       
       // Fetch messages where user is sender
       Query outgoingQuery = FirebaseFirestore.instance.collection('messages').where('sender_id', isEqualTo: userId);
       if (organizationId != null) {
           outgoingQuery = outgoingQuery.where('organization_id', isEqualTo: organizationId);
       }
       final outgoingDocs = await outgoingQuery.get();
           
       final db = await _dbService.database;

       for (var doc in incomingDocs.docs) {
          final data = doc.data() as Map<String, dynamic>;
          final msg = Message(
             id: doc.id,
             senderId: data['sender_id'] ?? '',
             recipientId: data['receiver_id'] ?? '',
             senderName: data['sender_name'] ?? 'Unknown',
             content: data['body'] ?? '',
             timestamp: (data['created_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
             isRead: data['is_read'] ?? false,
          );
          await db.insert('messages', msg.toJson(), conflictAlgorithm: ConflictAlgorithm.replace);
       }
       for (var doc in outgoingDocs.docs) {
          final data = doc.data() as Map<String, dynamic>;
          final msg = Message(
             id: doc.id,
             senderId: data['sender_id'] ?? '',
             recipientId: data['receiver_id'] ?? '',
             senderName: data['sender_name'] ?? 'Unknown',
             content: data['body'] ?? '',
             timestamp: (data['created_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
             isRead: data['is_read'] ?? false,
          );
          await db.insert('messages', msg.toJson(), conflictAlgorithm: ConflictAlgorithm.replace);
       }
       
       Logger.info('Successfully synced messages from cloud for user $userId');
    } catch (e) {
       Logger.error('Failed to sync messages from cloud', e);
    }
  }

  // Get conversation between two users
  Future<List<Message>> getConversation(String user1Id, String user2Id, {String? organizationId}) async {
    try {
      if (kIsWeb) {
        // Direct Firestore query for Web
        Query q1 = FirebaseFirestore.instance.collection('messages')
            .where('sender_id', isEqualTo: user1Id)
            .where('receiver_id', isEqualTo: user2Id);
        Query q2 = FirebaseFirestore.instance.collection('messages')
            .where('sender_id', isEqualTo: user2Id)
            .where('receiver_id', isEqualTo: user1Id);
            
        if (organizationId != null) {
          q1 = q1.where('organization_id', isEqualTo: organizationId);
          q2 = q2.where('organization_id', isEqualTo: organizationId);
        }
        
        // Firestore doesn't support logical OR for two different field conditions easily in one query without an external array.
        // So we run both q1 and q2, combine and sort in Dart.
        final docs1 = await q1.get();
        final docs2 = await q2.get();
        
        final List<Message> results = [];
        for (var doc in docs1.docs.followedBy(docs2.docs)) {
            final data = doc.data() as Map<String, dynamic>;
            results.add(Message(
               id: doc.id,
               senderId: data['sender_id'] ?? '',
               recipientId: data['receiver_id'] ?? '',
               senderName: data['sender_name'] ?? 'Unknown',
               content: data['body'] ?? '',
               timestamp: (data['created_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
               isRead: data['is_read'] ?? false,
            ));
        }
        results.sort((a, b) => a.timestamp.compareTo(b.timestamp));
        return results;
      }

      // Sync cloud messages so the new chats appear immediately
      await _syncMessagesFromCloud(user1Id, organizationId: organizationId);
      await _syncMessagesFromCloud(user2Id, organizationId: organizationId);
      
      final db = await _dbService.database;
      final results = await db.query(
        'messages',
        where: '(senderId = ? AND recipientId = ?) OR (senderId = ? AND recipientId = ?)',
        whereArgs: [user1Id, user2Id, user2Id, user1Id],
        orderBy: 'timestamp ASC', // Chat order
      );

      return results.map((data) => Message.fromJson(data)).toList();
    } catch (e) {
      Logger.error('Error fetching conversation', e);
      return [];
    }
  }

  // Get valid contacts (people contacted) for Inbox
  Future<List<String>> getContactedUserIds(String userId, {String? organizationId}) async {
    try {
      if (kIsWeb) {
        // Direct Firestore query for Web
        Query incomingQuery = FirebaseFirestore.instance.collection('messages').where('receiver_id', isEqualTo: userId);
        Query outgoingQuery = FirebaseFirestore.instance.collection('messages').where('sender_id', isEqualTo: userId);
        if (organizationId != null) {
            incomingQuery = incomingQuery.where('organization_id', isEqualTo: organizationId);
            outgoingQuery = outgoingQuery.where('organization_id', isEqualTo: organizationId);
        }
        
        final incomingDocs = await incomingQuery.get();
        final outgoingDocs = await outgoingQuery.get();
        
        final Set<String> contactIds = {};
        for (var doc in incomingDocs.docs) {
           final data = doc.data() as Map<String, dynamic>;
           if (data['sender_id'] != null && data['sender_id'] != userId) contactIds.add(data['sender_id']);
        }
        for (var doc in outgoingDocs.docs) {
           final data = doc.data() as Map<String, dynamic>;
           if (data['receiver_id'] != null && data['receiver_id'] != userId) contactIds.add(data['receiver_id']);
        }
        return contactIds.toList();
      }

      await _syncMessagesFromCloud(userId, organizationId: organizationId);
      
      final db = await _dbService.database;
      // Get all messages where user is sender or receiver
      final results = await db.query(
        'messages',
        columns: ['senderId', 'recipientId'],
        where: 'senderId = ? OR recipientId = ?',
        whereArgs: [userId, userId],
        orderBy: 'timestamp DESC',
      );

      final Set<String> contactIds = {};
      for (var row in results) {
        if (row['senderId'] != userId) contactIds.add(row['senderId'] as String);
        if (row['recipientId'] != userId) contactIds.add(row['recipientId'] as String);
      }
      return contactIds.toList();
    } catch (e) {
       Logger.error('Error fetching contacts', e);
       return [];
    }
  }

  Future<void> markMessageAsRead(String messageId) async {
    try {
      final db = await _dbService.database;
      await db.update(
        'messages', 
        {'isRead': 1},
        where: 'id = ?',
        whereArgs: [messageId]
      );
    } catch (e) {
      Logger.error('Error marking message as read', e);
    }
  }
}
