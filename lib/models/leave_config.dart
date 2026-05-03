


class LeaveType {
  final String id;
  final String? tenantId; // NEW
  final String name;
  final String description; // NEW
  final int annualQuota; // Represents max_days
  final int carryForwardLimit;
  final bool isPaid;
  final bool isConfigurable; // NEW
  final bool requiresApproval;
  final String genderApplicability; // 'All', 'Male', 'Female'
  final String? eligibilityCondition; // NEW
  final String? createdBy; // NEW
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? organizationId;
  
  LeaveType({
    required this.id,
    this.tenantId,
    this.organizationId,
    required this.name,
    this.description = '',
    required this.annualQuota,
    required this.carryForwardLimit,
    required this.isPaid,
    this.isConfigurable = true,
    required this.requiresApproval,
    required this.genderApplicability,
    this.eligibilityCondition,
    this.createdBy,
    required this.createdAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      if (tenantId != null) 'tenantId': tenantId,
      'name': name,
      'description': description,
      'annualQuota': annualQuota,
      'carryForwardLimit': carryForwardLimit,
      'isPaid': isPaid ? 1 : 0,
      'isConfigurable': isConfigurable ? 1 : 0,
      'requiresApproval': requiresApproval ? 1 : 0,
      'genderApplicability': genderApplicability,
      if (eligibilityCondition != null) 'eligibilityCondition': eligibilityCondition,
      if (createdBy != null) 'createdBy': createdBy,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory LeaveType.fromJson(Map<String, dynamic> json) {
    return LeaveType(
      id: json['id'],
      tenantId: json['tenantId'],
      name: json['name'],
      description: json['description'] ?? '',
      annualQuota: json['annualQuota'],
      carryForwardLimit: json['carryForwardLimit'],
      isPaid: json['isPaid'] == 1,
      isConfigurable: json['isConfigurable'] == 1 || json['isConfigurable'] == true,
      requiresApproval: json['requiresApproval'] == 1 || json['requiresApproval'] == true,
      genderApplicability: json['genderApplicability'],
      eligibilityCondition: json['eligibilityCondition'],
      createdBy: json['createdBy'],
      createdAt: DateTime.parse(json['createdAt']),
      updatedAt: DateTime.parse(json['updatedAt']),
    );
  }
}

class Holiday {
  final String id;
  final DateTime date;
  final String name;
  final bool isOptional;
  final int year;
  final DateTime createdAt;
  final DateTime updatedAt;

  Holiday({
    required this.id,
    required this.date,
    required this.name,
    required this.isOptional,
    required this.year,
    required this.createdAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'date': date.toIso8601String(),
      'name': name,
      'isOptional': isOptional ? 1 : 0,
      'year': year,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory Holiday.fromJson(Map<String, dynamic> json) {
    return Holiday(
      id: json['id'],
      date: DateTime.parse(json['date']),
      name: json['name'],
      isOptional: json['isOptional'] == 1,
      year: json['year'],
      createdAt: DateTime.parse(json['createdAt']),
      updatedAt: DateTime.parse(json['updatedAt']),
    );
  }
}
