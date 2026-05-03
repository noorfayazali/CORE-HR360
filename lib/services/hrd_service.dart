
import 'package:hr360/models/skill_management.dart';
import 'package:hr360/services/unified_database_service.dart';

import 'package:uuid/uuid.dart';

class HrdService {
  final UnifiedDatabaseService _dbService = UnifiedDatabaseService();

  // --- Skill Management ---

  Future<void> addSkill(Skill skill) async {
    final db = await _dbService.database;
    await db.insert('skills', skill.toJson());
  }

  Future<List<Skill>> getAllSkills() async {
    final db = await _dbService.database;
    final maps = await db.query('skills', orderBy: 'name ASC');
    return maps.map((e) => Skill.fromJson(e)).toList();
  }

  Future<void> updateEmployeeSkill(String employeeId, String skillId, int proficiency) async {
    final db = await _dbService.database;
    
    // Check if exists
    final exists = await db.query(
      'employee_skills', 
      where: 'employeeId = ? AND skillId = ?',
      whereArgs: [employeeId, skillId]
    );

    if (exists.isNotEmpty) {
      await db.update(
        'employee_skills',
        {
          'proficiencyLevel': proficiency,
          'lastAssessedDate': DateTime.now().toIso8601String(),
          'updatedAt': DateTime.now().toIso8601String(),
        },
        where: 'employeeId = ? AND skillId = ?',
        whereArgs: [employeeId, skillId],
      );
    } else {
      final skill = EmployeeSkill(
        id: const Uuid().v4(),
        employeeId: employeeId,
        skillId: skillId,
        proficiencyLevel: proficiency,
        lastAssessedDate: DateTime.now(),
        verificationSource: 'Self',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      await db.insert('employee_skills', skill.toJson());
    }
  }

  Future<List<EmployeeSkill>> getEmployeeSkills(String employeeId) async {
    final db = await _dbService.database;
    final maps = await db.query('employee_skills', where: 'employeeId = ?', whereArgs: [employeeId]);
    return maps.map((e) => EmployeeSkill.fromJson(e)).toList();
  }

  // --- Gap Analysis ---

  Future<void> setRoleRequirement(String designation, String skillId, int requiredProficiency) async {
    final db = await _dbService.database;
    final req = RoleRequirement(
      id: const Uuid().v4(),
      designation: designation,
      skillId: skillId,
      requiredProficiency: requiredProficiency,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
    await db.insert('role_requirements', req.toJson());
  }

  /// Returns a Map where key is Skill ID and value is the gap (negative means deficit).
  Future<Map<String, int>> getSkillGapAnalysis(String employeeId, String designation) async {
    final db = await _dbService.database;
    
    // Get Requirements
    final requiredMaps = await db.query('role_requirements', where: 'designation = ?', whereArgs: [designation]);
    final requirements = requiredMaps.map((e) => RoleRequirement.fromJson(e)).toList();

    // Get Employee Skills
    final empSkillMaps = await db.query('employee_skills', where: 'employeeId = ?', whereArgs: [employeeId]);
    final empSkills = empSkillMaps.map((e) => EmployeeSkill.fromJson(e)).toList();
    
    // Convert emp skills to map for O(1) lookup
    final Map<String, int> empSkillLevel = {
      for (var s in empSkills) s.skillId: s.proficiencyLevel
    };

    final Map<String, int> gapMap = {};

    for (var req in requirements) {
      final currentLevel = empSkillLevel[req.skillId] ?? 0;
      final gap = currentLevel - req.requiredProficiency;
      gapMap[req.skillId] = gap;
    }

    return gapMap;
  }
}
