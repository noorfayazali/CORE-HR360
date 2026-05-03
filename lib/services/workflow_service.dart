
import 'dart:convert';
import 'package:hr360/services/unified_database_service.dart';
import 'package:hr360/utils/logger.dart';
import 'package:uuid/uuid.dart';

enum WorkflowStatus { pending, approved, rejected, cancelled }

class WorkflowService {
  final UnifiedDatabaseService _dbService = UnifiedDatabaseService();

  // --- Definitions ---

  Future<void> createWorkflow(String name, String module, List<String> steps, {String? companyId}) async {
    final db = await _dbService.database;
    await db.insert('workflows', {
      'id': const Uuid().v4(),
      'name': name,
      'module': module,
      'steps': jsonEncode(steps),
      'isActive': 1,
      'companyId': companyId,
    });
  }

  Future<Map<String, dynamic>?> getWorkflowForModule(String module, {String? companyId}) async {
    final db = await _dbService.database;
    // Simple logic: get active workflow for module
    final results = await db.query(
      'workflows',
      where: 'module = ? AND isActive = 1',
      whereArgs: [module],
      limit: 1,
    );
    if (results.isEmpty) return null;
    return results.first;
  }

  // --- Execution ---

  Future<String> startApprovalProcess(String workflowId, String entityId, String requesterId) async {
    final db = await _dbService.database;
    final id = const Uuid().v4();
    
    await db.insert('approval_requests', {
      'id': id,
      'workflowId': workflowId,
      'entityId': entityId,
      'requesterId': requesterId,
      'currentStepIndex': 0,
      'status': WorkflowStatus.pending.name,
      'createdAt': DateTime.now().toIso8601String(),
      'updatedAt': DateTime.now().toIso8601String(),
    });

    Logger.info('Started workflow $id for entity $entityId');
    return id;
  }

  Future<void> processAction(String requestId, String actorId, String action, String comment) async {
    final db = await _dbService.database;
    
    // Get Request
    final requestMaps = await db.query('approval_requests', where: 'id = ?', whereArgs: [requestId]);
    if (requestMaps.isEmpty) throw Exception('Request not found');
    final request = requestMaps.first;
    
    // Get Workflow to know steps
    final workflowMaps = await db.query('workflows', where: 'id = ?', whereArgs: [request['workflowId']]);
    final workflow = workflowMaps.first;
    final steps = (jsonDecode(workflow['steps'] as String) as List).cast<String>();
    
    int currentIndex = request['currentStepIndex'] as int;
    String status = request['status'] as String;

    if (action == 'Approve') {
      if (currentIndex < steps.length - 1) {
        currentIndex++;
      } else {
        status = WorkflowStatus.approved.name;
      }
    } else if (action == 'Reject') {
      status = WorkflowStatus.rejected.name;
    }

    // Update Request
    await db.update('approval_requests', {
      'currentStepIndex': currentIndex,
      'status': status,
      'updatedAt': DateTime.now().toIso8601String(),
    }, where: 'id = ?', whereArgs: [requestId]);

    // Log History
    await db.insert('request_history', {
      'id': const Uuid().v4(),
      'requestId': requestId,
      'actorId': actorId,
      'action': action,
      'comment': comment,
      'timestamp': DateTime.now().toIso8601String(),
    });

    Logger.info('Workflow action processed: $action on $requestId');
  }

  Future<List<Map<String, dynamic>>> getPendingRequests(String approverRoleOrId) async {
    // In a real system, we'd match the 'current step' role to the user's role/ID.
    // For now, returning all pending for simplicity or strictly filtered if logic added.
    final db = await _dbService.database;
    return await db.query('approval_requests', where: 'status = ?', whereArgs: ['pending']);
  }
}
