
import 'package:uuid/uuid.dart';

enum ResignationStatus { pending, approved, rejected, withdrawn }

class Resignation {
  final String id;
  final String employeeId;
  final String reason;
  final DateTime submissionDate;
  final DateTime proposedLastWorkingDay;
  final DateTime? approvedLastWorkingDay;
  final ResignationStatus status;
  final String? managerComments;
  final String? exitInterviewId;
  final DateTime createdAt;
  final DateTime updatedAt;

  Resignation({
    required this.id,
    required this.employeeId,
    required this.reason,
    required this.submissionDate,
    required this.proposedLastWorkingDay,
    this.approvedLastWorkingDay,
    required this.status,
    this.managerComments,
    this.exitInterviewId,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Resignation.create({
    required String employeeId,
    required String reason,
    required DateTime proposedLastWorkingDay,
  }) {
    final now = DateTime.now();
    return Resignation(
      id: const Uuid().v4(),
      employeeId: employeeId,
      reason: reason,
      submissionDate: now,
      proposedLastWorkingDay: proposedLastWorkingDay,
      status: ResignationStatus.pending,
      createdAt: now,
      updatedAt: now,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'employeeId': employeeId,
      'reason': reason,
      'submissionDate': submissionDate.toIso8601String(),
      'proposedLastWorkingDay': proposedLastWorkingDay.toIso8601String(),
      'approvedLastWorkingDay': approvedLastWorkingDay?.toIso8601String(),
      'status': status.name,
      'managerComments': managerComments,
      'exitInterviewId': exitInterviewId,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory Resignation.fromJson(Map<String, dynamic> json) {
    return Resignation(
      id: json['id'],
      employeeId: json['employeeId'],
      reason: json['reason'],
      submissionDate: DateTime.parse(json['submissionDate']),
      proposedLastWorkingDay: DateTime.parse(json['proposedLastWorkingDay']),
      approvedLastWorkingDay: json['approvedLastWorkingDay'] != null 
          ? DateTime.parse(json['approvedLastWorkingDay']) 
          : null,
      status: ResignationStatus.values.firstWhere(
        (e) => e.name == json['status'], 
        orElse: () => ResignationStatus.pending
      ),
      managerComments: json['managerComments'],
      exitInterviewId: json['exitInterviewId'],
      createdAt: DateTime.parse(json['createdAt']),
      updatedAt: DateTime.parse(json['updatedAt']),
    );
  }
}
