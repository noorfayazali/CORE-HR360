
import 'dart:convert';

enum ComplianceCategory { labor, tax, safety, internal }

class ComplianceRule {
  final String id;
  final String region; // 'IN', 'US', 'global'
  final ComplianceCategory category;
  final String name;
  final String description;
  final Map<String, dynamic> config;
  final bool isBlocking;
  final String? alertMessage;

  ComplianceRule({
    required this.id,
    required this.region,
    required this.category,
    required this.name,
    required this.description,
    required this.config,
    this.isBlocking = false,
    this.alertMessage,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'region': region,
      'category': category.toString().split('.').last,
      'name': name,
      'description': description,
      'config': json.encode(config),
      'isBlocking': isBlocking ? 1 : 0,
      'alertMessage': alertMessage,
    };
  }
}

class ComplianceViolation {
  final String ruleId;
  final String entityId; // EmployeeID or TransactionID
  final String message;
  final DateTime timestamp;

  ComplianceViolation(this.ruleId, this.entityId, this.message, this.timestamp);
}
