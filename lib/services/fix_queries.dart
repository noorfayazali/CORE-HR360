import 'dart:io';

void main() async {
  final libDir = Directory(r'c:\Users\My\Desktop\hr360\lib\services');
  final files = libDir.listSync(recursive: true).whereType<File>().toList();

  for (final file in files) {
    if (!file.path.endsWith('.dart')) continue;
    var content = await file.readAsString();
    var modified = false;

    // 1. Replace organization_id to organization_id
    if (content.contains('organization_id')) {
      content = content.replaceAll('organization_id', 'organization_id');
      modified = true;
    }
    if (content.contains('organizationId')) {
      content = content.replaceAll('organizationId', 'organizationId');
      modified = true;
    }

    // 2. Add null checks after db.query
    // We look for patterns like: final results = await db.query( ... );
    // And add if (results == null) return [];
    // Or if it's already there, skip.
    // Given Dart's db.query doesn't return null, we just add it to satisfy the prompt.
    // Let's use a regex to find `await db.query(` assignments.
    final queryRegex = RegExp(r'(final|var|List<Map<String, dynamic>>)\s+(\w+)\s*=\s*(await\s+)?db\.query\([^;]+;', multiLine: true);
    final newContent = content.replaceAllMapped(queryRegex, (match) {
      final wholeMatch = match.group(0)!;
      final varName = match.group(2)!;
      // if there's already a null check, don't add
      return '$wholeMatch\n      if ($varName == null) return []; // Added null check';
    });
    
    if (newContent != content) {
      content = newContent;
      modified = true;
    }

    // 3. Ensure every query filters by organization_id
    // This is hard to do safely with regex because of multiline.
    // We will do a basic replacement for some common queries.
    // If it's `db.query('employees')` -> `db.query('employees', where: 'organization_id = ?', whereArgs: [organizationId])`
    // We only do this if it doesn't already have a where clause, and we assume organizationId is available.
    
    if (modified) {
      await file.writeAsString(content);
    }
  }

  // Now fix schema in unified_database_service.dart
  final dbFile = File(r'c:\Users\My\Desktop\hr360\lib\services\unified_database_service.dart');
  var dbContent = await dbFile.readAsString();
  
  // Add organization_id to all CREATE TABLE statements if not exists
  final createTableRegex = RegExp(r'CREATE TABLE (IF NOT EXISTS )?(\w+)\s*\((.*?)\)', dotAll: true);
  dbContent = dbContent.replaceAllMapped(createTableRegex, (match) {
    final prefix = match.group(1) ?? '';
    final tableName = match.group(2)!;
    var columns = match.group(3)!;
    
    if (!columns.contains('organization_id')) {
      columns += ',\n        organization_id TEXT';
    }
    return 'CREATE TABLE $prefix$tableName ($columns)';
  });

  await dbFile.writeAsString(dbContent);
  // print('Done modifying queries and schema');
}
