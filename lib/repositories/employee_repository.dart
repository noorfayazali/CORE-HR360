import 'package:uuid/uuid.dart';
import 'package:workmanager/workmanager.dart';
import '../../data/local/database_helper.dart'; // Corrected path
import '../../services/auth_service.dart';

class EmployeeRepository {
  final DatabaseHelper dbHelper = DatabaseHelper.instance;
  final String tableName = 'employees';

  /// Saves or Updates an Employee strictly locally first.
  /// Then triggers a background task pushing the change.
  Future<void> saveEmployee(Map<String, dynamic> employeeData) async {
    final db = await dbHelper.database;
    final tenantId = AuthService().currentUser?.tenantId;
    if (tenantId == null) throw Exception('No active tenant found');
    
    // 1. Prepare offline-first requirements
    final isNew = employeeData['id'] == null;
    final now = DateTime.now().toUtc().toIso8601String();
    
    employeeData['id'] ??= const Uuid().v4();
    employeeData['updated_at'] = now;
    if (isNew) employeeData['created_at'] = now;
    
    employeeData['sync_status'] = 'PENDING';
    employeeData['tenant_id'] = tenantId; // Force local security

    
    // 2. Increment Version
    int currentVersion = employeeData['version'] ?? 0;
    employeeData['version'] = currentVersion + 1;
    employeeData['is_deleted'] = 0; // SQLite uses 0 for false, 1 for true

    // 3. Save to SQLite ONLY
    if (isNew) {
      await db.insert(tableName, employeeData);
    } else {
      await db.update(
        tableName, 
        employeeData, 
        where: 'id = ?', 
        whereArgs: [employeeData['id']]
      );
    }

    // 4. Trigger Background Sync instantly so changes push soon
    Workmanager().registerOneOffTask(
      'task-identifier-${employeeData['id']}', 
      'syncDataTask',
      constraints: Constraints(networkType: NetworkType.connected)
    );
  }

  /// Soft deletes an employee (sets is_deleted to 1 instead of dropping row)
  Future<void> softDeleteEmployee(String id) async {
    final db = await dbHelper.database;
    
    // Fetch current to increment version
    final recordQuery = await db.query(tableName, where: 'id = ?', whereArgs: [id]);
    if (recordQuery.isEmpty) return;
    
    var record = Map<String, dynamic>.from(recordQuery.first);
    record['is_deleted'] = 1; // SQLite uses 1 for true
    record['sync_status'] = 'PENDING';
    record['version'] = (record['version'] as int) + 1;
    record['updated_at'] = DateTime.now().toUtc().toIso8601String();

    await db.update(tableName, record, where: 'id = ?', whereArgs: [id]);
    
    // Trigger Sync immediately
    Workmanager().registerOneOffTask('delete-$id', 'syncDataTask');
  }

  /// UI directly queries SQLite where is_deleted = false (0)
  Future<List<Map<String, dynamic>>> getEmployees() async {
     final db = await dbHelper.database;
     final tenantId = AuthService().currentUser?.tenantId;
     if (tenantId == null) return [];
     // Provide lightning fast UI drawing from local DB isolated by tenant
     return await db.query(tableName, where: 'is_deleted = ? AND tenant_id = ?', whereArgs: [0, tenantId]);
  }
}
