
import 'package:hr360/models/organization.dart';
import 'package:hr360/models/work_shift.dart';
import 'package:hr360/services/unified_database_service.dart';


class OrganizationService {
  final UnifiedDatabaseService _dbService = UnifiedDatabaseService();

  // --- Company ---
  Future<void> createCompany(Company company) async {
    final db = await _dbService.database;
    await db.insert('companies', company.toJson());
  }

  Future<Company?> getCompany(String id) async {
    final db = await _dbService.database;
    final results = await db.query('companies', where: 'id = ?', whereArgs: [id]);
    if (results.isEmpty) return null;
    return Company.fromJson(results.first);
  }

  // --- Branch ---
  Future<void> createBranch(Branch branch) async {
    final db = await _dbService.database;
    await db.insert('branches', branch.toJson());
  }

  Future<List<Branch>> getBranches(String companyId) async {
    final db = await _dbService.database;
    final results = await db.query('branches', where: 'companyId = ?', whereArgs: [companyId]);
    return results.map((e) => Branch.fromJson(e)).toList();
  }

  // --- Department ---
  Future<void> createDepartment(Department dep) async {
    final db = await _dbService.database;
    // Note: 'departments' table might need to be created if not exists, 
    // or we might represent departments as simple strings in 'employees' table for now 
    // but a dedicated table is better for enterprise. 
    // Assuming 'departments' table exists in the new schema update.
    await db.insert('departments', dep.toJson());
  }

  // --- Shifts ---
  Future<void> createShift(WorkShift shift) async {
    final db = await _dbService.database;
    await db.insert('work_shifts', shift.toJson());
  }

  Future<List<WorkShift>> getShifts() async {
    final db = await _dbService.database;
    final results = await db.query('work_shifts');
    return results.map((e) => WorkShift.fromJson(e)).toList();
  }
}
