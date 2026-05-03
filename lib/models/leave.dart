enum LeaveStatus { pending, approved, rejected, cancelled }

class Leave {
  final String id;
  final String employeeId;
  final String type;
  final DateTime startDate;
  final DateTime endDate;
  final int totalDays;
  final String reason;
  final LeaveStatus status;
  final String? approvedBy;
  final DateTime? approvedAt;
  final String? rejectionReason;
  final List<String> attachments;
  final DateTime appliedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  Leave({
    required this.id,
    required this.employeeId,
    required this.type,
    required this.startDate,
    required this.endDate,
    required this.totalDays,
    required this.reason,
    this.status = LeaveStatus.pending,
    this.approvedBy,
    this.approvedAt,
    this.rejectionReason,
    this.attachments = const [],
    required this.appliedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isPending => status == LeaveStatus.pending;
  
  bool get isApproved => status == LeaveStatus.approved;
  
  bool get isRejected => status == LeaveStatus.rejected;
  
  bool get isCancelled => status == LeaveStatus.cancelled;
  
  bool get isActive {
    final now = DateTime.now();
    return isApproved && startDate.isBefore(now) && endDate.isAfter(now);
  }

  String get typeDisplayName => type;

  Map<String, dynamic> toJson() => {
    'id': id,
    'employeeId': employeeId,
    'type': type,
    'startDate': startDate.toIso8601String(),
    'endDate': endDate.toIso8601String(),
    'totalDays': totalDays,
    'reason': reason,
    'status': status.name,
    'approvedBy': approvedBy,
    'approvedAt': approvedAt?.toIso8601String(),
    'rejectionReason': rejectionReason,
    'attachments': attachments,
    'appliedAt': appliedAt.toIso8601String(),
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory Leave.fromJson(Map<String, dynamic> json) => Leave(
    id: json['id'],
    employeeId: json['employeeId'],
    type: json['type'],
    startDate: DateTime.parse(json['startDate']),
    endDate: DateTime.parse(json['endDate']),
    totalDays: json['totalDays'],
    reason: json['reason'],
    status: LeaveStatus.values.firstWhere((s) => s.name == json['status'].toString().toLowerCase(), orElse: () => LeaveStatus.pending),
    approvedBy: json['approvedBy'],
    approvedAt: json['approvedAt'] != null ? DateTime.parse(json['approvedAt']) : null,
    rejectionReason: json['rejectionReason'],
    attachments: List<String>.from(json['attachments'] ?? []),
    appliedAt: DateTime.parse(json['appliedAt']),
    createdAt: DateTime.parse(json['createdAt']),
    updatedAt: DateTime.parse(json['updatedAt']),
  );

  Leave copyWith({
    String? id,
    String? employeeId,
    String? type,
    DateTime? startDate,
    DateTime? endDate,
    int? totalDays,
    String? reason,
    LeaveStatus? status,
    String? approvedBy,
    DateTime? approvedAt,
    String? rejectionReason,
    List<String>? attachments,
    DateTime? appliedAt,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => Leave(
    id: id ?? this.id,
    employeeId: employeeId ?? this.employeeId,
    type: type ?? this.type,
    startDate: startDate ?? this.startDate,
    endDate: endDate ?? this.endDate,
    totalDays: totalDays ?? this.totalDays,
    reason: reason ?? this.reason,
    status: status ?? this.status,
    approvedBy: approvedBy ?? this.approvedBy,
    approvedAt: approvedAt ?? this.approvedAt,
    rejectionReason: rejectionReason ?? this.rejectionReason,
    attachments: attachments ?? this.attachments,
    appliedAt: appliedAt ?? this.appliedAt,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
}

class LeaveBalance {
  final String employeeId;
  final int year;
  final Map<String, int> totalLeaves;
  final Map<String, int> usedLeaves;
  final Map<String, int> pendingLeaves;

  LeaveBalance({
    required this.employeeId,
    required this.year,
    required this.totalLeaves,
    required this.usedLeaves,
    required this.pendingLeaves,
  });

  Map<String, int> get availableLeaves {
    final Map<String, int> available = {};
    for (final type in totalLeaves.keys) {
      final total = totalLeaves[type] ?? 0;
      final used = usedLeaves[type] ?? 0;
      final pending = pendingLeaves[type] ?? 0;
      available[type] = total - used - pending;
    }
    return available;
  }

  Map<String, dynamic> toJson() => {
    'employeeId': employeeId,
    'year': year,
    'totalLeaves': totalLeaves,
    'usedLeaves': usedLeaves,
    'pendingLeaves': pendingLeaves,
  };

  factory LeaveBalance.fromJson(Map<String, dynamic> json) => LeaveBalance(
    employeeId: json['employeeId'],
    year: json['year'],
    totalLeaves: Map<String, int>.from(json['totalLeaves'] as Map),
    usedLeaves: Map<String, int>.from(json['usedLeaves'] as Map),
    pendingLeaves: Map<String, int>.from(json['pendingLeaves'] as Map),
  );
}
