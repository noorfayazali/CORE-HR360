import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('hr360_offline.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    String path;
    if (kIsWeb) {
      path = filePath;
    } else {
      final dbPath = await getDatabasesPath();
      path = join(dbPath, filePath);
    }

    return await openDatabase(
      path,
      version: 1,
      onCreate: _createDB,
    );
  }

  Future _createDB(Database db, int version) async {
    const idType = 'TEXT PRIMARY KEY';
    const textType = 'TEXT NOT NULL';

    // Core fields applied to every synced table
    const syncFields = '''
      tenant_id TEXT NOT NULL,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      is_deleted INTEGER DEFAULT 0,
      sync_status TEXT NOT NULL,
      version INTEGER NOT NULL
    ''';

    // 1. Employees Table
    await db.execute('''
      CREATE TABLE employees (
        id $idType,
        first_name $textType,
        last_name $textType,
        email $textType,
        $syncFields
      )
    ''');

    // 2. Leave Records Table example
    await db.execute('''
      CREATE TABLE leave_records (
        id $idType,
        employee_id $textType,
        leave_type $textType,
        start_date TEXT NOT NULL,
        end_date TEXT NOT NULL,
        status $textType,
        $syncFields
      )
    ''');

    // 3. Conflict Logs Table
    await db.execute('''
      CREATE TABLE conflict_logs (
        id $idType,
        tenant_id $textType,
        table_name $textType,
        record_id $textType,
        conflict_details TEXT,
        resolved_at TEXT NOT NULL
      )
    ''');

    // Add indexes for fast lookups during push/pull syncs
    await db.execute('CREATE INDEX idx_employee_tenant ON employees(tenant_id)');
    await db.execute('CREATE INDEX idx_emp_sync_status ON employees(sync_status)');
    await db.execute('CREATE INDEX idx_emp_updated_at ON employees(updated_at)');
    
    await db.execute('CREATE INDEX idx_leave_tenant ON leave_records(tenant_id)');
    await db.execute('CREATE INDEX idx_leave_sync_status ON leave_records(sync_status)');
    await db.execute('CREATE INDEX idx_leave_updated_at ON leave_records(updated_at)');
  }
}
