
import 'package:uuid/uuid.dart';

class HrPolicy {
  final String id;
  final String title;
  final String description;
  final String category;
  final String version;
  final String filePath;
  final DateTime effectiveDate;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  HrPolicy({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.version,
    required this.filePath,
    required this.effectiveDate,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  });

  factory HrPolicy.create({
    required String title,
    required String description,
    required String category,
    required String version,
    required String filePath,
    required DateTime effectiveDate,
  }) {
    final now = DateTime.now();
    return HrPolicy(
      id: const Uuid().v4(),
      title: title,
      description: description,
      category: category,
      version: version,
      filePath: filePath,
      effectiveDate: effectiveDate,
      isActive: true,
      createdAt: now,
      updatedAt: now,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'category': category,
      'version': version,
      'filePath': filePath,
      'effectiveDate': effectiveDate.toIso8601String(),
      'isActive': isActive ? 1 : 0,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory HrPolicy.fromJson(Map<String, dynamic> json) {
    return HrPolicy(
      id: json['id'],
      title: json['title'],
      description: json['description'],
      category: json['category'],
      version: json['version'],
      filePath: json['filePath'],
      effectiveDate: DateTime.parse(json['effectiveDate']),
      isActive: json['isActive'] == 1,
      createdAt: DateTime.parse(json['createdAt']),
      updatedAt: DateTime.parse(json['updatedAt']),
    );
  }
}

class PolicyAcknowledgment {
  final String id;
  final String policyId;
  final String employeeId;
  final DateTime acknowledgedAt;
  final String policyVersion;
  final String signature;

  PolicyAcknowledgment({
    required this.id,
    required this.policyId,
    required this.employeeId,
    required this.acknowledgedAt,
    required this.policyVersion,
    required this.signature,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'policyId': policyId,
      'employeeId': employeeId,
      'acknowledgedAt': acknowledgedAt.toIso8601String(),
      'policyVersion': policyVersion,
      'signature': signature,
    };
  }

  factory PolicyAcknowledgment.fromJson(Map<String, dynamic> json) {
    return PolicyAcknowledgment(
      id: json['id'],
      policyId: json['policyId'],
      employeeId: json['employeeId'],
      acknowledgedAt: DateTime.parse(json['acknowledgedAt']),
      policyVersion: json['policyVersion'],
      signature: json['signature'],
    );
  }
}
