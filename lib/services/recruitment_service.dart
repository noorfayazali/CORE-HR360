import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:hr360/services/unified_database_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

class RecruitmentService {
  final UnifiedDatabaseService _databaseService = UnifiedDatabaseService();
  final Uuid _uuid = const Uuid();

  Future<void> initialize() async {
    if (kIsWeb) {
      // No initialization needed for shared_preferences
      return;
    }
    await _databaseService.initialize();
  }

  Future<void> addRecruitmentRecord({
    required String position,
    required String department,
    required String jobDescription,
    required String requirements,
    String status = 'open',
  }) async {
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      final recruitmentJson = prefs.getStringList('recruitment') ?? [];
      final recruitmentId = _uuid.v4();
      final now = DateTime.now().toIso8601String();

      final recruitmentData = {
        'id': recruitmentId,
        'position': position,
        'department': department,
        'jobDescription': jobDescription,
        'requirements': requirements,
        'status': status,
        'createdAt': now,
        'updatedAt': now,
      };

      recruitmentJson.add(jsonEncode(recruitmentData));
      await prefs.setStringList('recruitment', recruitmentJson);
    } else {
      final recruitmentId = _uuid.v4();
      final now = DateTime.now().toIso8601String();

      final recruitmentData = {
        'id': recruitmentId,
        'position': position,
        'department': department,
        'jobDescription': jobDescription,
        'requirements': requirements,
        'status': status,
        'createdAt': now,
        'updatedAt': now,
      };

      await _databaseService.db.insert('recruitment', recruitmentData);
    }
  }

  Future<List<Map<String, dynamic>>> getRecruitmentRecords() async {
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      final recruitmentJson = prefs.getStringList('recruitment') ?? [];
      final recruitmentList = recruitmentJson.map((e) => jsonDecode(e) as Map<String, dynamic>).toList();
      recruitmentList.sort((a, b) => b['createdAt'].compareTo(a['createdAt']));
      return recruitmentList;
    } else {
      return await _databaseService.db.query(
        'recruitment',
        orderBy: 'createdAt DESC',
      );
    }
  }

  // Bridge to UnifiedDatabaseService for candidates
  Future<List<Map<String, dynamic>>> getCandidates() async {
     try {
       final db = await _databaseService.ensureReady();
       return await db.query('candidates');
     } catch (e) {
       return [];
     }
  }

  Future<void> hireCandidate(String candidateId) async {
    final db = await _databaseService.ensureReady();
    
    // 1. Get candidate details
    final candidates = await db.query(
      'candidates', 
      where: 'id = ?', 
      whereArgs: [candidateId]
    );
    
    if (candidates.isEmpty) throw Exception('Candidate not found');
    final candidate = candidates.first;

    // 2. Insert into employees
    final now = DateTime.now();
    await db.insert('employees', {
      'id': _uuid.v4(),
      'userId': _uuid.v4(), // Generate placeholder User ID
      'organizationId': candidate['organization_id'] ?? 'default_tenant', // Connect to Organization
      'employeeId': 'EMP-${now.millisecondsSinceEpoch.toString().substring(8)}', // Generate unique Employee ID
      'firstName': candidate['first_name'] ?? 'Unknown',
      'lastName': candidate['last_name'] ?? 'Candidate',
      'email': candidate['email'] ?? 'unknown@email.com',
      'designation': candidate['current_position'] ?? 'New Hire',
      'department': 'General', 
      'joiningDate': now.toIso8601String(),
      'status': 'active',
      'salary': 0.0,
      'createdAt': now.toIso8601String(),
      'updatedAt': now.toIso8601String(),
      // Add missing required fields with defaults
      'dateOfBirth': DateTime(2000, 1, 1).toIso8601String(),
      'gender': 'Not Specified',
      'maritalStatus': 'single', // Matches MaritalStatus enum (string)
      'address': 'Not Provided',
      'city': 'Unknown',
      'state': 'Unknown',
      'postalCode': '000000',
      'country': 'Unknown',
      'employmentType': 'fullTime', // Matches EmploymentType enum
      'phoneNumber': candidate['phone_number'],
    });

    // 3. Update candidate status
    await db.update(
      'candidates', 
      {'status': 'hired'},
      where: 'id = ?',
      whereArgs: [candidateId]
    );
  }
}
