import 'dart:convert';

enum RuleType { payroll, leave, overtime, deduction, tax }

class CalculationRule {
  final String id;
  final String name; 
  final RuleType type;
  final String description;
  final String formula; 
  final Map<String, dynamic> parameters; 
  final int version;
  final bool isActive;
  final DateTime effectiveFrom;
  final DateTime? effectiveTo;
  final DateTime createdAt;
  
  // Enterprise V3 Fields
  final String? ruleCode;
  final List<String>? dependencyRules;
  final String? triggerEvent;

  CalculationRule({
    required this.id,
    required this.name,
    required this.type,
    required this.description,
    required this.formula,
    required this.parameters,
    required this.version,
    required this.isActive,
    required this.effectiveFrom,
    this.effectiveTo,
    required this.createdAt,
    this.ruleCode,
    this.dependencyRules,
    this.triggerEvent,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'type': type.name,
    'description': description,
    'formula': formula,
    'parameters': jsonEncode(parameters),
    'version': version,
    'isActive': isActive ? 1 : 0,
    'effectiveFrom': effectiveFrom.toIso8601String(),
    'effectiveTo': effectiveTo?.toIso8601String(),
    'createdAt': createdAt.toIso8601String(),
    'rule_code': ruleCode,
    'dependency_rules': dependencyRules != null ? jsonEncode(dependencyRules) : null,
    'trigger_event': triggerEvent,
  };

  // Alias for compatibility
  Map<String, dynamic> toJson() => toMap();

  factory CalculationRule.fromMap(Map<String, dynamic> map) => CalculationRule(
    id: map['id'],
    name: map['name'],
    type: RuleType.values.firstWhere((e) => e.name == map['type'], orElse: () => RuleType.payroll),
    description: map['description'],
    formula: map['formula'],
    parameters: map['parameters'] is String ? jsonDecode(map['parameters']) : (map['parameters'] ?? {}),
    version: map['version'],
    isActive: map['isActive'] == 1,
    effectiveFrom: DateTime.parse(map['effectiveFrom']),
    effectiveTo: map['effectiveTo'] != null ? DateTime.parse(map['effectiveTo']) : null,
    createdAt: DateTime.parse(map['createdAt']),
    ruleCode: map['rule_code'],
    dependencyRules: map['dependency_rules'] != null 
        ? (jsonDecode(map['dependency_rules']) as List).cast<String>() 
        : [],
    triggerEvent: map['trigger_event'],
  );
  
  factory CalculationRule.fromJson(Map<String, dynamic> json) => CalculationRule.fromMap(json);
}

class CalculationLog {
  final String id;
  final String ruleId;
  final String ruleName;
  final int ruleVersion;
  final String employeeId;
  final String transactionId; // e.g., Payroll ID
  final Map<String, dynamic> inputs;
  final double result;
  final DateTime timestamp;

  CalculationLog({
    required this.id,
    required this.ruleId,
    required this.ruleName,
    required this.ruleVersion,
    required this.employeeId,
    required this.transactionId,
    required this.inputs,
    required this.result,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'ruleId': ruleId,
    'ruleName': ruleName,
    'ruleVersion': ruleVersion,
    'employeeId': employeeId,
    'transactionId': transactionId,
    'inputs': inputs.toString(),
    'result': result,
    'timestamp': timestamp.toIso8601String(),
  };

  factory CalculationLog.fromJson(Map<String, dynamic> json) => CalculationLog(
    id: json['id'],
    ruleId: json['ruleId'],
    ruleName: json['ruleName'],
    ruleVersion: json['ruleVersion'],
    employeeId: json['employeeId'],
    transactionId: json['transactionId'],
    inputs: json['inputs'] is String ? {} : json['inputs'] ?? {},
    result: json['result'],
    timestamp: DateTime.parse(json['timestamp']),
  );
}
