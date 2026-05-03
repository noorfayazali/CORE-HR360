


class Skill {
  final String id;
  final String name;
  final String category; // 'Technical', 'Soft Skill', 'Language'
  final String description;
  final DateTime createdAt;
  final DateTime updatedAt;

  Skill({
    required this.id,
    required this.name,
    required this.category,
    required this.description,
    required this.createdAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'category': category,
      'description': description,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory Skill.fromJson(Map<String, dynamic> json) {
    return Skill(
      id: json['id'],
      name: json['name'],
      category: json['category'],
      description: json['description'],
      createdAt: DateTime.parse(json['createdAt']),
      updatedAt: DateTime.parse(json['updatedAt']),
    );
  }
}

class EmployeeSkill {
  final String id;
  final String employeeId;
  final String skillId;
  final int proficiencyLevel; // 1 to 5
  final DateTime lastAssessedDate;
  final String verificationSource; // 'Self', 'Manager', 'Test'
  final DateTime createdAt;
  final DateTime updatedAt;

  EmployeeSkill({
    required this.id,
    required this.employeeId,
    required this.skillId,
    required this.proficiencyLevel,
    required this.lastAssessedDate,
    required this.verificationSource,
    required this.createdAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'employeeId': employeeId,
      'skillId': skillId,
      'proficiencyLevel': proficiencyLevel,
      'lastAssessedDate': lastAssessedDate.toIso8601String(),
      'verificationSource': verificationSource,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory EmployeeSkill.fromJson(Map<String, dynamic> json) {
    return EmployeeSkill(
      id: json['id'],
      employeeId: json['employeeId'],
      skillId: json['skillId'],
      proficiencyLevel: json['proficiencyLevel'],
      lastAssessedDate: DateTime.parse(json['lastAssessedDate']),
      verificationSource: json['verificationSource'],
      createdAt: DateTime.parse(json['createdAt']),
      updatedAt: DateTime.parse(json['updatedAt']),
    );
  }
}

class RoleRequirement {
  final String id;
  final String designation;
  final String skillId;
  final int requiredProficiency;
  final DateTime createdAt;
  final DateTime updatedAt;

  RoleRequirement({
    required this.id,
    required this.designation,
    required this.skillId,
    required this.requiredProficiency,
    required this.createdAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'designation': designation,
      'skillId': skillId,
      'requiredProficiency': requiredProficiency,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory RoleRequirement.fromJson(Map<String, dynamic> json) {
    return RoleRequirement(
      id: json['id'],
      designation: json['designation'],
      skillId: json['skillId'],
      requiredProficiency: json['requiredProficiency'],
      createdAt: DateTime.parse(json['createdAt']),
      updatedAt: DateTime.parse(json['updatedAt']),
    );
  }
}
