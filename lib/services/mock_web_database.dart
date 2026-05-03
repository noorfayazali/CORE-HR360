import 'package:sqflite/sqflite.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class MockWebDatabase implements Database {
  @override
  String get path => 'mock_web_db';

  @override
  bool get isOpen => true;

  @override
  Future<void> close() async {}

  @override
  Future<int> delete(String table, {String? where, List<Object?>? whereArgs}) async {
    return 0;
  }

  @override
  Future<void> execute(String sql, [List<Object?>? arguments]) async {}

  @override
  Future<int> insert(String table, Map<String, Object?> values, {String? nullColumnHack, ConflictAlgorithm? conflictAlgorithm}) async {
    return 1;
  }

  @override
  Future<List<Map<String, Object?>>> query(String table, {bool? distinct, List<String>? columns, String? where, List<Object?>? whereArgs, String? groupBy, String? having, String? orderBy, int? limit, int? offset}) async {
    if (table == 'leave_requests' || table == 'leaves') {
       if (kIsWeb) {
          final prefs = await SharedPreferences.getInstance();
          final leavesJson = prefs.getStringList('leaves') ?? [];
          return leavesJson.map((e) => jsonDecode(e) as Map<String, dynamic>).toList();
       }
    }
    return [];
  }

  @override
  Future<int> rawDelete(String sql, [List<Object?>? arguments]) async {
    return 0;
  }

  @override
  Future<int> rawInsert(String sql, [List<Object?>? arguments]) async {
    return 1;
  }

  @override
  Future<List<Map<String, Object?>>> rawQuery(String sql, [List<Object?>? arguments]) async {
    return [];
  }

  @override
  Future<int> rawUpdate(String sql, [List<Object?>? arguments]) async {
    return 0;
  }

  @override
  Future<T> transaction<T>(Future<T> Function(Transaction txn) action, {bool? exclusive}) async {
    throw UnimplementedError('Transactions not supported in mock web DB');
  }

  @override
  Future<int> update(String table, Map<String, Object?> values, {String? where, List<Object?>? whereArgs, ConflictAlgorithm? conflictAlgorithm}) async {
    return 0;
  }
  
  @override
  Batch batch() {
    throw UnimplementedError('Batch not supported in mock web DB');
  }
  
  Future<int> getVersion() async => 1;
  
  Future<void> setVersion(int version) async {}
  
  @override
  Database get database => this;
  
  @override
  Future<T> devInvokeMethod<T>(String method, [Object? arguments]) async {
    throw UnimplementedError();
  }

  @override
  Future<T> devInvokeSqlMethod<T>(String method, String sql, [List<Object?>? arguments]) async {
    throw UnimplementedError();
  }

  @override
  Future<T> readTransaction<T>(Future<T> Function(Transaction txn) action) async {
    throw UnimplementedError();
  }

  @override
  Future<QueryCursor> queryCursor(String table, {int? bufferSize, bool? distinct, List<String>? columns, String? where, List<Object?>? whereArgs, String? groupBy, String? having, String? orderBy, int? limit, int? offset}) async {
    throw UnimplementedError();
  }

  @override
  Future<QueryCursor> rawQueryCursor(String sql, List<Object?>? arguments, {int? bufferSize}) async {
    throw UnimplementedError();
  }
}
