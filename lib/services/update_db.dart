import 'dart:io';

void main() async {
  final file = File(r'c:\Users\My\Desktop\hr360\lib\services\unified_database_service.dart');
  var content = await file.readAsString();

  // 1. Fix imports
  content = content.replaceAll(
      "import 'package:hr360/services/sqflite_web_stub.dart' \n    if (dart.library.html) 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart' \n    if (dart.library.js_interop) 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';",
      "import 'package:hr360/services/sqflite_web_stub.dart' \n    if (dart.library.html) 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart' \n    if (dart.library.js_interop) 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';");
  // Actually, we don't need to change the import structure if it works, BUT user wants NO custom env imports.
  // We can just keep the conditional import, but remove NoWebWorker usages.

  content = content.replaceAll(RegExp(r'import.*mock_web_database\.dart.*;\n'), '');

  // 2. Fix Database Initialization
  final initMatch = RegExp(r'if \(kIsWeb\) \{(\s*)// Web platform support[^}]+sqflite\.databaseFactory = databaseFactoryFfiWeb;(\s*)//[^}]+\}', multiLine: true).firstMatch(content);
  if (initMatch != null) {
      // print('Found Web Init');
  }

  // Rewrite initialization logic exactly as user asked
  content = content.replaceAll(
'''      if (kIsWeb) {
        // Web platform support
        Logger.info('Web platform detected, initializing sqflite_ffi_web');
        // Initialize web factory if available
        sqflite.databaseFactory = databaseFactoryFfiWeb;
        // Do NOT return here, continue to initialization
      }

      // Check if we're on a desktop platform
      final isDesktop = isWindows || isLinux || isMacOS;

      if (isDesktop && !_factoryInitialized) {
        Logger.info('Desktop platform detected, initializing sqflite_ffi');
        sqflite_ffi.sqfliteFfiInit();
        sqflite.databaseFactory = sqflite_ffi.databaseFactoryFfi;
        _factoryInitialized = true;
      }''', 
'''      if (kIsWeb) {
        sqflite.databaseFactory = databaseFactoryFfiWeb;
      } else if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
        sqflite_ffi.sqfliteFfiInit();
        sqflite.databaseFactory = sqflite_ffi.databaseFactoryFfi;
      }'''
  );

  // 3. Remove databaseFactoryFfiWebNoWebWorker references completely
  // Find try-catch blocks with it
  content = content.replaceAll(RegExp(r'''\s*try\s*\{\s*_db\s*=\s*await\s*databaseFactoryFfiWebNoWebWorker[^}]+\}\s*catch\s*\([^}]+\}\s*''', multiLine: true), '');
  content = content.replaceAll(RegExp(r'''if \(kIsWeb\) \{\s*Logger\.warning\('Web Database [^\n]+\n(?:[^}]+)\}\s*return;\s*\}''', multiLine: true), '');

  // Also remove mock database returns
  content = content.replaceAll(RegExp(r'''\s*if\s*\(kIsWeb\)\s*\{\s*Logger\.warning\('Returning MockWebDatabase[^}]+\}\s*''', multiLine: true), '');
  
  // Replace the openDatabase options to remove weird version differences
  content = content.replaceAll('databaseFactoryFfiWeb!.openDatabase', 'sqflite.databaseFactory.openDatabase');

  await file.writeAsString(content);
  // print('Done modifying initialization');
}
