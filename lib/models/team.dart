import 'package:hr360/models/employee_json_serializable.dart';

class Team {
  final String id;
  final String name;
  final String description;
  final String managerId;
  final String organizationId;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<Employee> members;

  Team({
    required this.id,
    required this.name,
    required this.description,
    required this.managerId,
    required this.organizationId,
    required this.createdAt,
    required this.updatedAt,
    this.members = const [],
  });

  factory Team.fromJson(Map<String, dynamic> json) {
    return Team(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      description: json['description'] ?? '',
      managerId: json['manager_id'] ?? '',
      organizationId: json['organization_id'] ?? '',
      createdAt: json['created_at'] != null 
          ? DateTime.parse(json['created_at'])
          : DateTime.now(),
      updatedAt: json['updated_at'] != null 
          ? DateTime.parse(json['updated_at'])
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'manager_id': managerId,
      'organization_id': organizationId,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  Team copyWith({
    String? id,
    String? name,
    String? description,
    String? managerId,
    String? organizationId,
    DateTime? createdAt,
    DateTime? updatedAt,
    List<Employee>? members,
  }) {
    return Team(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      managerId: managerId ?? this.managerId,
      organizationId: organizationId ?? this.organizationId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      members: members ?? this.members,
    );
  }
}

class TeamMember {
  final String id;
  final String teamId;
  final String employeeId;
  final DateTime createdAt;

  TeamMember({
    required this.id,
    required this.teamId,
    required this.employeeId,
    required this.createdAt,
  });

  factory TeamMember.fromJson(Map<String, dynamic> json) {
    return TeamMember(
      id: json['id'] ?? '',
      teamId: json['team_id'] ?? '',
      employeeId: json['employee_id'] ?? '',
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'team_id': teamId,
      'employee_id': employeeId,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
