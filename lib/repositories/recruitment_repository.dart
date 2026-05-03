import 'package:hr360/services/unified_database_service.dart';
import 'package:hr360/utils/logger.dart';
import 'package:uuid/uuid.dart';
import 'dart:math';

class RecruitmentRepository {
  final UnifiedDatabaseService _dbService = UnifiedDatabaseService();
  final Uuid _uuid = const Uuid();

  Future<String?> getCandidateIdByEmail(String email) async {
    try {
      final db = await _dbService.database;
      final results = await db.query(
        'users',
        columns: ['id'],
        where: 'email = ?',
        whereArgs: [email],
      );
      if (results.isNotEmpty) {
        return results.first['id'] as String?;
      }
      return null;
    } catch (e) {
      Logger.error('Error fetching candidate ID by email', e);
      return null;
    }
  }

  Future<bool> isCandidateExisting(String email) async {
    final id = await getCandidateIdByEmail(email);
    return id != null;
  }

  Future<String> getOrCreateCandidate(String email, {String? id}) async {
    final existingId = await getCandidateIdByEmail(email);
    if (existingId != null) return existingId;

    // Create new candidate
    final newId = id ?? _uuid.v4();
    final now = DateTime.now().toIso8601String();
    
    try {
      final db = await _dbService.database;
      await db.insert('users', {
        'id': newId,
        'email': email,
        'role': 'CANDIDATE', 
        'firstName': 'Candidate',
        'lastName': 'External',
        'passwordHash': 'TEMP_HASH', 
        'createdAt': now,
        'updatedAt': now,
        'status': 'ai_interview_pending',
      });
      return newId;
    } catch (e) {
      Logger.error('Error creating candidate', e);
      throw e;
    }
  }

  Future<void> scheduleInterview({
    required String? candidateId,
    required String jobRole,
    required List<String> skills,
    required String interviewType,
    required DateTime scheduledDate,
  }) async {
    try {
      final db = await _dbService.database;
      final id = _uuid.v4();
      final now = DateTime.now().toIso8601String();

      await db.insert('video_interviews', {
        'id': id,
        'candidate_id': candidateId ?? 'external_pending',
        'candidate_name': 'Candidate', // Placeholder until profile linked
        'position': jobRole,
        'status': 'scheduled',
        'interview_type': interviewType,
        'scheduled_at': scheduledDate.toIso8601String(),
        'recorded_at': now, // Used for sorting or creation time
        // Storing extra meta in ai_analysis or similar if needed, or ignoring skills for now
      });
    } catch (e) {
      Logger.error('Error scheduling interview', e);
      throw e;
    }
  }

  Future<String> createTempCredentials(String candidateId, String email, DateTime expiry) async {
    const chars = 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final random = Random();
    final String tempPassword = String.fromCharCodes(Iterable.generate(
      6, (_) => chars.codeUnitAt(random.nextInt(chars.length))));
      
    try {
      final db = await _dbService.database;
      await db.update('users', {
        'passwordHash': tempPassword,
        'updatedAt': DateTime.now().toIso8601String(),
      }, where: 'id = ?', whereArgs: [candidateId]);
      
      return tempPassword;
    } catch (e) {
      Logger.error('Failed to update temp credentials', e);
      return 'DEMO123';
    }
  }

  Future<List<Map<String, dynamic>>> getScheduledInterviews() async {
    try {
      final db = await _dbService.database;
      final results = await db.query(
        'video_interviews',
        where: 'status = ?',
        whereArgs: ['scheduled'],
        orderBy: 'scheduled_at ASC',
      );
      
      return results.map((row) {
        final scheduledAt = DateTime.tryParse(row['scheduled_at'] as String? ?? '');
        return {
           ...row,
          'candidate_name_derived': row['candidate_name'],
          'email': '', // Not in video_interviews, generic placeholder
          'job_role': row['position'],
          'scheduled_date': scheduledAt != null ? '${scheduledAt.year.toString().padLeft(4, '0')}-${scheduledAt.month.toString().padLeft(2, '0')}-${scheduledAt.day.toString().padLeft(2, '0')}' : '',
          'scheduled_time': scheduledAt != null ? '${scheduledAt.hour.toString().padLeft(2, '0')}:${scheduledAt.minute.toString().padLeft(2, '0')}' : '',
          'final_score': row['overall_score'], // Might be null for scheduled
          'status': row['status'],
        };
      }).toList();
    } catch (e) {
      Logger.error('Error fetching scheduled interviews', e);
      return [];
    }
  }

  Future<Map<String, dynamic>?> getNextInterviewForCandidate(String candidateId) async {
    try {
      final db = await _dbService.database;
      final results = await db.query(
        'video_interviews',
        where: 'candidate_id = ? AND status = ?',
        whereArgs: [candidateId, 'scheduled'],
        orderBy: 'scheduled_at ASC',
        limit: 1,
      );
      if (results.isNotEmpty) {
        return results.first;
      }
      return null;
    } catch (e) {
      Logger.error('Error fetching next interview for candidate', e);
      return null;
    }
  }

  Future<void> scheduleHRRound(String candidateId, String position, DateTime scheduledDate) async {
    try {
      final db = await _dbService.database;
      final id = _uuid.v4();
      final now = DateTime.now().toIso8601String();

      await db.insert('video_interviews', {
        'id': id,
        'candidate_id': candidateId,
        'position': position,
        'status': 'scheduled',
        'interview_type': 'HR Round',
        'scheduled_at': scheduledDate.toIso8601String(),
        'recorded_at': now,
      });
    } catch (e) {
      Logger.error('Error scheduling HR round', e);
      throw e;
    }
  }

  Future<void> hireCandidate(String candidateId, String organizationId, String newRole) async {
    try {
      final db = await _dbService.database;

      // Update users table
      await db.update('users', {
        'role': 'employee',
        'status': 'active',
        'updatedAt': DateTime.now().toIso8601String(),
      }, where: 'id = ?', whereArgs: [candidateId]);

      // Note: Full employee conversion might require inserting into 'employees'
      // For now, we update the user's role and status as requested.
      
      // Attempt to insert into employees table based on users data
      final userRecords = await db.query('users', where: 'id = ?', whereArgs: [candidateId]);
      if (userRecords.isNotEmpty) {
        final user = userRecords.first;
        final employeeIdString = 'EMP-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';
        
        await db.insert('employees', {
          'id': _uuid.v4(),
          'userId': candidateId,
          'employeeId': employeeIdString,
          'firstName': user['firstName'] ?? 'New',
          'lastName': user['lastName'] ?? 'Employee',
          'email': user['email'] ?? '',
          'designation': newRole,
          'status': 'Active',
          'tenantId': organizationId,
          'tenant_id': organizationId,
          'joiningDate': DateTime.now().toIso8601String(),
          'createdAt': DateTime.now().toIso8601String(),
        });
      }
    } catch (e) {
      Logger.error('Error hiring candidate', e);
      throw e;
    }
  }
}
