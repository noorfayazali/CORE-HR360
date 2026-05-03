import 'package:cloud_firestore/cloud_firestore.dart';
import '../local/database_helper.dart';
import 'conflict_resolver.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../utils/logger.dart';

class SyncEngine {
  final FirebaseFirestore firestore = FirebaseFirestore.instance;
  final DatabaseHelper dbHelper = DatabaseHelper.instance;
  final ConflictResolver conflictResolver = ConflictResolver();
  
  // Define tables/collections to be synced
  final List<String> syncTables = ['employees', 'leave_records'];

  Future<String?> _getCurrentTenantId() async {
    final prefs = await SharedPreferences.getInstance();
    String? tenantId = prefs.getString('tenant_id');
    
    // Fallback to decode it from Firebase Auth Custom Claims if not in prefs
    if (tenantId == null) {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final idTokenResult = await user.getIdTokenResult();
        tenantId = idTokenResult.claims?['tenant_id'] as String?;
        if (tenantId != null) {
          await prefs.setString('tenant_id', tenantId);
        }
      }
    }
    return tenantId;
  }

  Future<void> syncAll() async {
    try {
      // 1. PUSH Pending Changes to Firestore
      await pushPendingChanges();
      
      // 2. PULL Incremental Changes from Firestore
      await pullIncrementalChanges();
      
      await _logSync('SUCCESS', 'PULL & PUSH', 0);
    } catch (e) {
      await _logSync('FAILED', 'SYNC', 0, error: e.toString());
      rethrow; // Rethrow to let Workmanager handle retry
    }
  }

  Future<void> pushPendingChanges() async {
    final tenantId = await _getCurrentTenantId();
    if (tenantId == null) {
      Logger.warning('SyncEngine push: No tenant_id available, skipping push.');
      return;
    }
    
    final db = await dbHelper.database;
    
    for (String table in syncTables) {
      // Select all local PENDING records
      final pendingRecords = await db.query(
        table,
        where: 'sync_status = ?',
        whereArgs: ['PENDING'],
      );

      if (pendingRecords.isEmpty) continue;

      // Use Firestore Batches
      WriteBatch fbBatch = firestore.batch();
      List<String> successfullyPushedIds = [];

      try {
        for (var record in pendingRecords) {
            String recordId = record['id'] as String;
            var toPush = Map<String, dynamic>.from(record);
            toPush['sync_status'] = 'SYNCED'; // Assume success
            toPush['tenant_id'] = tenantId; // Force override safely
            
            DocumentReference docRef = firestore.collection(table).doc(recordId);
            fbBatch.set(docRef, toPush, SetOptions(merge: true)); // UPSERT behavior
            successfullyPushedIds.add(recordId);
        }

        // Commit Firestore Batch
        await fbBatch.commit();

        // Update local to SYNCED
        Batch localBatch = db.batch();
        for (String id in successfullyPushedIds) {
          localBatch.update(
            table,
            {'sync_status': 'SYNCED'},
            where: 'id = ?',
            whereArgs: [id],
          );
        }
        await localBatch.commit(noResult: true);
        Logger.info('Successfully pushed ${successfullyPushedIds.length} records to $table');
      } catch (e) {
        // Log Error, Workmanager will retry
        Logger.error('Error pushing to Firestore table $table', e);
      }
    }
  }

  Future<void> pullIncrementalChanges() async {
    final tenantId = await _getCurrentTenantId();
    if (tenantId == null) {
      Logger.warning('SyncEngine pull: No tenant_id available, skipping pull.');
      return;
    }
    
    final db = await dbHelper.database;
    final prefs = await SharedPreferences.getInstance();
    
    for (String table in syncTables) {
      String lastSyncKey = 'last_sync_${table}_$tenantId';
      // Fallback date - a very old date
      String lastSyncIso = prefs.getString(lastSyncKey) ?? DateTime.utc(2000).toIso8601String();

      try {
          final querySnapshot = await firestore
              .collection(table)
              .where('tenant_id', isEqualTo: tenantId)
              .where('updated_at', isGreaterThan: lastSyncIso)
              .orderBy('updated_at', descending: false)
              .get();

          if (querySnapshot.docs.isEmpty) continue;

          Batch localBatch = db.batch();
          DateTime maxUpdated = DateTime.parse(lastSyncIso);

          for (var doc in querySnapshot.docs) {
            Map<String, dynamic> remoteRecord = doc.data();
            
            // Check if record exists locally
            final localResult = await db.query(table, where: 'id = ?', whereArgs: [remoteRecord['id']]);
            
            if (localResult.isNotEmpty) {
               final localRecord = localResult.first;
               
               if (localRecord['sync_status'] == 'PENDING' || localRecord['sync_status'] == 'FAILED') {
                  // Conflict Detected
                  final winningRecord = conflictResolver.resolve(localRecord, remoteRecord);
                  
                  localBatch.update(
                    table,
                    winningRecord,
                    where: 'id = ?',
                    whereArgs: [winningRecord['id']]
                  );
                  
                  await _logConflict(table, winningRecord['id'], 'Version Conflict Checked');
               } else {
                  // No conflict, just update safely
                  remoteRecord['sync_status'] = 'SYNCED';
                  localBatch.update(table, remoteRecord, where: 'id = ?', whereArgs: [remoteRecord['id']]);
               }
            } else {
               // Insert new record
               remoteRecord['sync_status'] = 'SYNCED';
               localBatch.insert(table, remoteRecord);
            }

            DateTime recordUpdateAt = DateTime.parse(remoteRecord['updated_at']);
            if (recordUpdateAt.isAfter(maxUpdated)) maxUpdated = recordUpdateAt;
          }

          await localBatch.commit(noResult: true);
          await prefs.setString(lastSyncKey, maxUpdated.toIso8601String());
          Logger.info('Successfully pulled ${querySnapshot.docs.length} records for $table');
      } catch (e) {
          Logger.error('Error pulling from Firestore table $table', e);
      }
    }
  }

  Future<void> _logConflict(String table, String id, String details) async {
    final db = await dbHelper.database;
    await db.insert('conflict_logs', {
      'id': DateTime.now().millisecondsSinceEpoch.toString(), 
      'table_name': table,
      'record_id': id,
      'conflict_details': details,
      'resolved_at': DateTime.now().toUtc().toIso8601String()
    });
  }

  Future<void> _logSync(String status, String type, int count, {String? error}) async {
      // Optional: Add logging to purely track background sync statuses over time
      Logger.info('Sync Status: $status, Type: $type, Count: $count, Error: $error');
  }
}
