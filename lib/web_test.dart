import 'package:flutter/material.dart';
import 'package:hr360/services/unified_database_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  try {
    debugPrint('Testing UnifiedDatabaseService on web...');
    final service = UnifiedDatabaseService();
    await service.initialize();
    
    final db = await service.database;
    debugPrint('Inserting test row...');
    await db.insert('users', {
      'id': 'test-123',
      'email': 'test@example.com',
      'role': 'Admin'
    });
    
    debugPrint('Querying test row...');
    final rows = await db.query('users', where: 'id = ?', whereArgs: ['test-123']);
    debugPrint('Success: ${rows.length} rows found.');
    
    debugPrint('Closing db...');
    await service.close();
  } catch (e, stack) {
    debugPrint('Caught error: $e');
    debugPrint(stack.toString());
  }
  
  runApp(MaterialApp(home: Scaffold(body: Center(child: Text('Unified DB Web Test')))));
}
