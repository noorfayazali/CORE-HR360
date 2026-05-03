import 'package:hr360/services/unified_database_service.dart';
import 'package:hr360/services/notifications_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:hr360/utils/logger.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

class TaskItem {
  final String id;
  final String assigneeId;
  final String assignerId;
  final String title;
  final String description;
  final String status;
  final double progress;
  final DateTime createdAt;
  final DateTime updatedAt;

  TaskItem({
    required this.id,
    required this.assigneeId,
    required this.assignerId,
    required this.title,
    required this.description,
    required this.status,
    required this.progress,
    required this.createdAt,
    required this.updatedAt,
  });

  factory TaskItem.fromMap(Map<String, dynamic> map) {
    return TaskItem(
      id: map['id'] ?? '',
      assigneeId: map['assigneeId'] ?? '',
      assignerId: map['assignerId'] ?? '',
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      status: map['status'] ?? 'Pending',
      progress: (map['progress'] ?? 0.0).toDouble(),
      createdAt: DateTime.tryParse(map['createdAt'] ?? '') ?? DateTime.now(),
      updatedAt: DateTime.tryParse(map['updatedAt'] ?? '') ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'assigneeId': assigneeId,
      'assignerId': assignerId,
      'title': title,
      'description': description,
      'status': status,
      'progress': progress,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }
}

class TaskService {
  final UnifiedDatabaseService _dbService = UnifiedDatabaseService();
  final Uuid _uuid = const Uuid();
  final NotificationsService _notificationService = NotificationsService();

  Future<Database> get _db async => await _dbService.database;

  Future<List<TaskItem>> getTasksForEmployee(String employeeId) async {
    try {
      final db = await _db;
      
      // 1. Get from local SQLite first
      final maps = await db.query(
        'tasks',
        where: 'assigneeId = ?',
        whereArgs: [employeeId],
        orderBy: 'createdAt DESC',
      );
      final localTasks = maps.map((data) => TaskItem.fromMap(data)).toList();

      // 2. Attempt to sync from Firestore
      try {
        final snapshot = await FirebaseFirestore.instance
            .collection('tasks')
            .where('assigneeId', isEqualTo: employeeId)
            .get(const GetOptions(source: Source.serverAndCache));
            
        for (var doc in snapshot.docs) {
           final data = doc.data();
           final task = TaskItem.fromMap(data);
           // Cache locally
           await db.insert('tasks', task.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
        }
      } catch (e) {
        Logger.warning('Failed to fetch tasks from Firestore: $e');
      }

      // 3. Return from local SQLite so we include any offline-created tasks
      final finalMaps = await db.query(
        'tasks',
        where: 'assigneeId = ?',
        whereArgs: [employeeId],
        orderBy: 'createdAt DESC',
      );
      return finalMaps.map((data) => TaskItem.fromMap(data)).toList();
    } catch (e) {
      Logger.error('Failed to get tasks for employee: $employeeId', e);
      return [];
    }
  }

  Future<void> createTask({
    required String assigneeId,
    required String assignerId,
    required String title,
    required String description,
  }) async {
    try {
      final db = await _db;
      final now = DateTime.now();
      
      final task = TaskItem(
        id: _uuid.v4(),
        assigneeId: assigneeId,
        assignerId: assignerId,
        title: title,
        description: description,
        status: 'Pending',
        progress: 0.0,
        createdAt: now,
        updatedAt: now,
      );

      await db.insert(
        'tasks',
        task.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      // Save to Firestore - Fail safe (fire and forget)
      FirebaseFirestore.instance.collection('tasks').doc(task.id).set(task.toMap(), SetOptions(merge: true)).catchError((e) {
        Logger.warning('Failed to sync task creation to Firestore: $e');
      });

      // Send notification to assignee via cloud service
      await _notificationService.createNotification(
        employeeId: assigneeId,
        title: 'New Task Assigned',
        message: 'You have been assigned a new task: $title',
        type: 'task',
      );
    } catch (e) {
      Logger.error('Failed to create task', e);
      rethrow;
    }
  }

  Future<void> updateTaskProgress(String taskId, double progress, String status) async {
    try {
      final db = await _db;
      final now = DateTime.now();
      
      await db.update(
        'tasks',
        {
          'progress': progress,
          'status': status,
          'updatedAt': now.toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [taskId],
      );

      // Try to sync to Firestore (fire and forget)
      FirebaseFirestore.instance.collection('tasks').doc(taskId).set({
        'progress': progress,
        'status': status,
        'updatedAt': now.toIso8601String(),
      }, SetOptions(merge: true)).catchError((e) {
        Logger.warning('Failed to sync task progress to Firestore: $e');
      });

      if (status == 'Completed') {
        // Fetch task to get assignerId
        final maps = await db.query(
          'tasks',
          where: 'id = ?',
          whereArgs: [taskId],
          limit: 1,
        );
        if (maps.isNotEmpty) {
          final task = TaskItem.fromMap(maps.first);
          
          await _notificationService.createNotification(
            employeeId: task.assignerId,
            title: 'Task Completed',
            message: 'Task "${task.title}" has been completed.',
            type: 'task',
          );
        }
      }
    } catch (e) {
      Logger.error('Failed to update task progress', e);
      rethrow;
    }
  }

  Future<void> deleteTask(String taskId) async {
    try {
      final db = await _db;
      await db.delete(
        'tasks',
        where: 'id = ?',
        whereArgs: [taskId],
      );

      // Also try to delete from Firestore (fire and forget)
      FirebaseFirestore.instance.collection('tasks').doc(taskId).delete().catchError((e) {
        Logger.warning('Failed to delete task from Firestore: $e');
      });
    } catch (e) {
      Logger.error('Failed to delete task', e);
      rethrow;
    }
  }
}
