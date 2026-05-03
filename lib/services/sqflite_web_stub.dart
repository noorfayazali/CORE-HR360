import 'package:sqflite/sqflite.dart';

/// Stub for web support on non-web platforms
DatabaseFactory? get databaseFactoryFfiWeb => null;

/// Stub for no-web-worker web support on non-web platforms
DatabaseFactory? get databaseFactoryFfiWebNoWebWorker => null;
