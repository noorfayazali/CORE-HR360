
import 'package:hr360/models/hr_policy.dart';
import 'package:hr360/services/unified_database_service.dart';
import 'package:hr360/utils/logger.dart';
import 'package:uuid/uuid.dart';

class PolicyService {
  final UnifiedDatabaseService _dbService = UnifiedDatabaseService();

  Future<void> createPolicy(HrPolicy policy) async {
    try {
      final db = await _dbService.database;
      await db.insert('policies', policy.toJson());
      Logger.info('Created policy: ${policy.title}');
    } catch (e) {
      Logger.error('Error creating policy', e);
      rethrow;
    }
  }

  Future<List<HrPolicy>> getAllPolicies({bool activeOnly = true}) async {
    try {
      final db = await _dbService.database;
      final whereClause = activeOnly ? 'isActive = 1' : null;
      final maps = await db.query('policies', where: whereClause, orderBy: 'createdAt DESC');
      return maps.map((e) => HrPolicy.fromJson(e)).toList();
    } catch (e) {
      Logger.error('Error fetching policies', e);
      return [];
    }
  }

  Future<List<HrPolicy>> getPendingPolicies(String employeeId) async {
    try {
      final db = await _dbService.database;
      
      // Get all active policies
      final policies = await getAllPolicies(activeOnly: true);
      
      // Get all acknowledgments for this employee
      final acknowledgments = await db.query(
        'policy_acknowledgments',
        where: 'employeeId = ?',
        whereArgs: [employeeId],
      );

      final acknowledgedPolicyIds = acknowledgments.map((e) => e['policyId'] as String).toSet();

      // Filter out policies that have been acknowledged
      // Note: Ideally check for version match too, but for now ID is sufficient
      return policies.where((p) => !acknowledgedPolicyIds.contains(p.id)).toList();
    } catch (e) {
      Logger.error('Error fetching pending policies', e);
      return [];
    }
  }

  Future<void> acknowledgePolicy(String policyId, String employeeId, String signature) async {
    try {
      final db = await _dbService.database;
      
      // Fetch policy to get version
      final policyMaps = await db.query('policies', where: 'id = ?', whereArgs: [policyId]);
      if (policyMaps.isEmpty) throw Exception('Policy not found');
      final policy = HrPolicy.fromJson(policyMaps.first);

      final acknowledgment = PolicyAcknowledgment(
        id: const Uuid().v4(),
        policyId: policyId,
        employeeId: employeeId,
        acknowledgedAt: DateTime.now(),
        policyVersion: policy.version,
        signature: signature,
      );

      await db.insert('policy_acknowledgments', acknowledgment.toJson());
      Logger.info('Policy $policyId acknowledged by $employeeId');
    } catch (e) {
      Logger.error('Error acknowledging policy', e);
      rethrow;
    }
  }
}
