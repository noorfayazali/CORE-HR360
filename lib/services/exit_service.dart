
import 'package:hr360/models/exit_management.dart';
import 'package:hr360/utils/logger.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:hr360/services/unified_database_service.dart';

class ExitService {
  final UnifiedDatabaseService _dbService = UnifiedDatabaseService();

  Future<void> submitResignation(Resignation resignation) async {
    try {
      final db = await _dbService.database;
      await db.insert('resignations', resignation.toJson());
      Logger.info('Resignation submitted for ${resignation.employeeId}');
      
      // Also sync to Firestore for cross-device support
      await FirebaseFirestore.instance
          .collection('resignations')
          .doc(resignation.id)
          .set(resignation.toJson());
          
      // Trigger notifications to Manager and HR (Placeholder)
    } catch (e) {
      Logger.error('Error submitting resignation', e);
      rethrow;
    }
  }

  Future<void> updateResignationStatus(String id, ResignationStatus status, {String? comments, DateTime? approvedLastDay}) async {
    final db = await _dbService.database;
    final updates = {
      'status': status.name,
      'updatedAt': DateTime.now().toIso8601String(),
    };
    if (comments != null) updates['managerComments'] = comments;
    if (approvedLastDay != null) updates['approvedLastWorkingDay'] = approvedLastDay.toIso8601String();

    await db.update('resignations', updates, where: 'id = ?', whereArgs: [id]);
    
    try {
        await FirebaseFirestore.instance.collection('resignations').doc(id).update(updates);
        
        // If approved, update employee status to inactive and set exit date
        if (status == ResignationStatus.approved) {
           final maps = await db.query('resignations', where: 'id = ?', whereArgs: [id], limit: 1);
           if (maps.isNotEmpty) {
               final resignation = Resignation.fromJson(maps.first);
               final lastWorkingDay = approvedLastDay ?? resignation.proposedLastWorkingDay;
               
               final empUpdates = {
                  'status': 'inactive',
                  'exitDate': lastWorkingDay.toIso8601String()
               };
               
               await db.update('employees', empUpdates, where: 'id = ?', whereArgs: [resignation.employeeId]);
               
               // Attempt to update Firestore as well
               try {
                   final empDocs = await FirebaseFirestore.instance.collection('employees').where('id', isEqualTo: resignation.employeeId).limit(1).get();
                   if (empDocs.docs.isNotEmpty) {
                       await empDocs.docs.first.reference.update(empUpdates);
                       
                       // Also update users collection if it exists
                       final userDocs = await FirebaseFirestore.instance.collection('users').doc(resignation.employeeId).get();
                       if (userDocs.exists) {
                          await userDocs.reference.update({'status': 'inactive'});
                       }
                   }
               } catch (e) {
                   Logger.error('Failed to sync employee exit to cloud: $e');
               }
           }
        }
    } catch (e) {
        Logger.error('Failed to sync resignation update to cloud: $e');
    }
  }

  Future<Resignation?> getResignation(String employeeId) async {
    final db = await _dbService.database;
    final maps = await db.query('resignations', where: 'employeeId = ?', whereArgs: [employeeId], orderBy: 'createdAt DESC', limit: 1);
    if (maps.isEmpty) return null;
    return Resignation.fromJson(maps.first);
  }

  Future<List<Resignation>> getAllResignations() async {
    final db = await _dbService.database;
    final maps = await db.query('resignations', orderBy: 'createdAt DESC');
    return maps.map((e) => Resignation.fromJson(e)).toList();
  }
}
