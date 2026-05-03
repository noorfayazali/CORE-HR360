import 'package:hr360/services/unified_database_service.dart';
import 'package:hr360/services/employee_service.dart';
import 'package:hr360/models/team.dart';
import 'package:hr360/models/employee_json_serializable.dart';
import 'package:hr360/services/audit_service.dart';
import 'package:hr360/utils/logger.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:hr360/models/audit_log.dart';

class TeamService {
  final UnifiedDatabaseService _dbService = UnifiedDatabaseService();
  final AuditService _auditService = AuditService();
  final Uuid _uuid = const Uuid();

  Future<Database> get _db async => await _dbService.database;

  /// Generate a unique ID
  String _generateId() => _uuid.v4();

  /// Create a new team
  Future<String> createTeam(Team team, {String? performedByUserId}) async {
    try {
      final db = await _db;
      final String teamId = team.id.isEmpty ? _generateId() : team.id;
      final newTeam = team.copyWith(id: teamId);

      // Local SQLite
      await db.insert(
        'teams',
        newTeam.toJson(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      // Remote Firestore - Fail safe for offline/permission issues (fire and forget)
      FirebaseFirestore.instance
          .collection('teams')
          .doc(teamId)
          .set(newTeam.toJson(), SetOptions(merge: true))
          .catchError((e) {
        Logger.warning('Failed to sync team to Firestore, continuing locally: $e');
      });

      await _auditService.logAction(
        userId: performedByUserId ?? 'system',
        userEmail: 'system',
        action: AuditAction.create,
        entityType: 'Team',
        entityId: teamId,
        description: 'Team created: ${newTeam.name}',
      );

      return teamId;
    } catch (e) {
      Logger.error('Error creating team', e);
      throw Exception('Failed to create team: $e');
    }
  }

  /// Update an existing team
  Future<void> updateTeam(Team team, {String? performedByUserId}) async {
    try {
      final db = await _db;

      // Local SQLite
      await db.update(
        'teams',
        team.toJson(),
        where: 'id = ?',
        whereArgs: [team.id],
      );

      // Remote Firestore - Fail safe (fire and forget)
      FirebaseFirestore.instance
          .collection('teams')
          .doc(team.id)
          .set(team.toJson(), SetOptions(merge: true))
          .catchError((e) {
        Logger.warning('Failed to sync team update to Firestore, continuing locally: $e');
      });

      await _auditService.logAction(
        userId: performedByUserId ?? 'system',
        userEmail: 'system',
        action: AuditAction.update,
        entityType: 'Team',
        entityId: team.id,
        description: 'Team updated: ${team.name}',
      );
    } catch (e) {
      Logger.error('Error updating team', e);
      throw Exception('Failed to update team: $e');
    }
  }

  /// Delete a team completely
  Future<void> deleteTeam(String teamId, {String? performedByUserId}) async {
    try {
      final db = await _db;
      
      // Delete team members first
      await db.delete('team_members', where: 'team_id = ?', whereArgs: [teamId]);

      // Local SQLite
      await db.delete('teams', where: 'id = ?', whereArgs: [teamId]);

      // Remote Firestore - Fail safe (fire and forget)
      try {
        final batch = FirebaseFirestore.instance.batch();
        
        final membersSnapshot = await FirebaseFirestore.instance
            .collection('team_members')
            .where('team_id', isEqualTo: teamId)
            .get();
            
        for (var doc in membersSnapshot.docs) {
          batch.delete(doc.reference);
        }
        
        batch.delete(FirebaseFirestore.instance.collection('teams').doc(teamId));
        batch.commit().catchError((e) {
          Logger.warning('Failed to sync team deletion to Firestore, continuing locally: $e');
        });
      } catch (e) {
        Logger.warning('Failed to query or create batch for team deletion: $e');
      }

      await _auditService.logAction(
        userId: performedByUserId ?? 'system',
        userEmail: 'system',
        action: AuditAction.delete,
        entityType: 'Team',
        entityId: teamId,
        description: 'Team deleted',
      );
    } catch (e) {
      Logger.error('Error deleting team', e);
      throw Exception('Failed to delete team: $e');
    }
  }

  /// Get teams managed by a specific user within an organization
  Future<List<Team>> getTeamsByManager(String managerId, String organizationId) async {
    try {
      final db = await _db;
      
      // Try fetching from local SQLite first
      final results = await db.query(
        'teams',
        where: 'manager_id = ? AND organization_id = ?',
        whereArgs: [managerId, organizationId],
      );

      final localTeams = results.map((e) => Team.fromJson(e)).toList();

      // Attempt to sync from Firestore
      try {
        final snapshot = await FirebaseFirestore.instance
            .collection('teams')
            .where('manager_id', isEqualTo: managerId)
            .where('organization_id', isEqualTo: organizationId)
            .get(const GetOptions(source: Source.serverAndCache));
            
        for (var doc in snapshot.docs) {
           final team = Team.fromJson(doc.data());
           // Cache locally
           await db.insert('teams', team.toJson(), conflictAlgorithm: ConflictAlgorithm.replace);
        }
      } catch (e) {
        Logger.warning('Failed to fetch teams from Firestore. Continuing with local data: $e');
      }

      // Final Read from local DB ensures offline-created teams are included
      final finalResults = await db.query(
        'teams',
        where: 'manager_id = ? AND organization_id = ?',
        whereArgs: [managerId, organizationId],
      );
      return finalResults.map((e) => Team.fromJson(e)).toList();
    } catch (e) {
      Logger.error('Error getting teams by manager', e);
      return [];
    }
  }

  /// Get available employees in the same organization for team assignment
  Future<List<Employee>> getAvailableEmployeesInOrganization(String organizationId) async {
    try {
      final employeeService = EmployeeService();
      // EmployeeService automatically handles syncing remote and local records
      // and checking organization_id / organizationId / tenantId correctly.
      return await employeeService.getEmployees(organizationId: organizationId);
    } catch (e) {
      Logger.error('Error fetching employees in organization: $organizationId', e);
      return [];
    }
  }

  /// Add member to team
  Future<void> addMemberToTeam(String teamId, String employeeId, {String? performedByUserId}) async {
    try {
       final db = await _db;
       
       // Check if member already exists in team
       final existing = await db.query(
         'team_members',
         where: 'team_id = ? AND employee_id = ?',
         whereArgs: [teamId, employeeId]
       );
       
       if (existing.isNotEmpty) return; // Already in team
       
       final member = TeamMember(
         id: _generateId(),
         teamId: teamId,
         employeeId: employeeId,
         createdAt: DateTime.now()
       );
       
       // Local SQLite
       await db.insert('team_members', member.toJson());
       
       // Remote Firestore - Fail safe (fire and forget)
       FirebaseFirestore.instance
           .collection('team_members')
           .doc(member.id)
           .set(member.toJson(), SetOptions(merge: true))
           .catchError((e) {
         Logger.warning('Failed to sync member addition to Firestore, continuing locally: $e');
       });
           
       await _auditService.logAction(
        userId: performedByUserId ?? 'system',
        userEmail: 'system',
        action: AuditAction.update,
        entityType: 'Team',
        entityId: teamId,
        description: 'Added employee $employeeId to team',
      );
    } catch (e) {
      Logger.error('Error adding member to team', e);
      throw Exception('Failed to add member to team: $e');
    }
  }

  /// Remove member from team
  Future<void> removeMemberFromTeam(String teamId, String employeeId, {String? performedByUserId}) async {
    try {
      final db = await _db;
      
      // Get member id first
      final existing = await db.query(
         'team_members',
         where: 'team_id = ? AND employee_id = ?',
         whereArgs: [teamId, employeeId]
      );
      
      if (existing.isEmpty) return;
      
      final memberId = existing.first['id'] as String;
      
      // Local SQLite
      await db.delete('team_members', where: 'id = ?', whereArgs: [memberId]);
      
      // Remote Firestore - Fail safe (fire and forget)
      FirebaseFirestore.instance.collection('team_members').doc(memberId).delete().catchError((e) {
        Logger.warning('Failed to sync member removal to Firestore, continuing locally: $e');
      });
      
      await _auditService.logAction(
        userId: performedByUserId ?? 'system',
        userEmail: 'system',
        action: AuditAction.update,
        entityType: 'Team',
        entityId: teamId,
        description: 'Removed employee $employeeId from team',
      );
    } catch (e) {
      Logger.error('Error removing member from team', e);
      throw Exception('Failed to remove member from team: $e');
    }
  }
  
  /// Get all employees (members) for a specific team
  Future<List<Employee>> getTeamMembers(String teamId) async {
    try {
      final db = await _db;
      
      // Get all team member mappings
      final mappings = await db.query('team_members', where: 'team_id = ?', whereArgs: [teamId]);
      if (mappings.isEmpty) return [];
      
      final employeeIds = mappings.map((e) => e['employee_id'] as String).toList();
      
      // Batch fetch employees mapping safely
      if (employeeIds.isNotEmpty) {
        final queryMarks = List.filled(employeeIds.length, '?').join(',');
        final employeesData = await db.query(
          'employees',
          where: 'id IN ($queryMarks)',
          whereArgs: employeeIds
        );
        
        final employeeService = EmployeeService();
        final List<Employee> mappedEmployees = [];
        
        for (final e in employeesData) {
          try {
             final mutableData = employeeService.parseDbRow(e);
             mappedEmployees.add(Employee.fromJson(mutableData));
          } catch(err) {
             Logger.warning('Skipped mapping member due to format error: $err');
          }
        }
        return mappedEmployees;
      }
      return [];
    } catch (e) {
      Logger.error('Error getting team members for teamId: $teamId', e);
      return [];
    }
  }
}
