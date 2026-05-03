


enum AuditAction { create, update, delete, login, logout, approve, reject, export }

class AuditLog {
  final String id;
  final String userId;
  final String userEmail;
  final AuditAction action;
  final String entityType; // 'Employee', 'Payroll', 'Policy'
  final String entityId;
  final String? description;
  final String ipAddress;
  final DateTime timestamp;

  AuditLog({
    required this.id,
    required this.userId,
    required this.userEmail,
    required this.action,
    required this.entityType,
    required this.entityId,
    this.description,
    required this.ipAddress,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'userId': userId,
    'userEmail': userEmail,
    'action': action.name,
    'entityType': entityType,
    'entityId': entityId,
    'description': description,
    'ipAddress': ipAddress,
    'timestamp': timestamp.toIso8601String(),
  };

  factory AuditLog.fromJson(Map<String, dynamic> json) => AuditLog(
    id: json['id'],
    userId: json['userId'],
    userEmail: json['userEmail'],
    action: AuditAction.values.firstWhere((e) => e.name == json['action']),
    entityType: json['entityType'],
    entityId: json['entityId'],
    description: json['description'],
    ipAddress: json['ipAddress'],
    timestamp: DateTime.parse(json['timestamp']),
  );
}
