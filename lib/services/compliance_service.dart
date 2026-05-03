
import 'package:hr360/services/unified_database_service.dart';
import 'package:hr360/models/compliance_models.dart';


class ComplianceService {
  final UnifiedDatabaseService _dbService = UnifiedDatabaseService();

  // --- Rule Management ---

  Future<void> addRule(ComplianceRule rule) async {
    final db = await _dbService.database;
    await db.insert('compliance_rules', rule.toMap());
  }

  Future<List<ComplianceViolation>> checkPayrollCompliance(String employeeId, double netPay, double deductions) async {
    final violations = <ComplianceViolation>[];
    
    // Example: Minimum Wage Check (Hardcoded rule logic for demo, usually dynamic)
    if (netPay < 5000) { // Example threshold
       violations.add(ComplianceViolation(
         'min_wage', employeeId, 'Net pay below minimum wage threshold', DateTime.now()
       ));
    }

    // Log violations
    if (violations.isNotEmpty) {
      await _logViolations(violations);
    }
    
    return violations;
  }

  Future<List<ComplianceViolation>> checkWorkHourCompliance(String employeeId, double totalHours) async {
    final violations = <ComplianceViolation>[];
    
    // Max 48 hours logic
    if (totalHours > 48) {
       violations.add(ComplianceViolation(
         'max_hours', employeeId, 'Work hours exceeded statutory limit (48h)', DateTime.now()
       ));
    }

    if (violations.isNotEmpty) {
      await _logViolations(violations);
    }
    
    return violations;
  }

  Future<void> _logViolations(List<ComplianceViolation> violations) async {
    final db = await _dbService.database;
    final batch = db.batch();
    
    for (var v in violations) {
      batch.insert('compliance_logs', {
        'id': DateTime.now().millisecondsSinceEpoch.toString(), // Simple ID
        'ruleId': v.ruleId,
        'entityId': v.entityId,
        'message': v.message,
        'timestamp': v.timestamp.toIso8601String(),
      });
    }
    
    await batch.commit();
  }
}
