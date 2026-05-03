enum UserRole { admin, hr, manager, employee, candidate, student }

enum UserStatus { active, inactive, suspended }

class User {
  final String id;
  final String email;
  final String firstName;
  final String lastName;
  final UserRole role;
  final UserStatus status;
  final String? profilePicture;
  final String? phoneNumber;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool twoFactorEnabled;
  final DateTime? lastLoginAt;
  final String? collegeName;
  final String? rollNumber;
  final String? branch;
  final String? organizationId;
  final bool mustChangePassword;

  User({
    required this.id,
    required this.email,
    required this.firstName,
    required this.lastName,
    required this.role,
    this.status = UserStatus.active,
    this.profilePicture,
    this.phoneNumber,
    required this.createdAt,
    required this.updatedAt,
    this.twoFactorEnabled = false,
    this.lastLoginAt,
    this.collegeName,
    this.rollNumber,
    this.branch,
    this.organizationId,
    this.mustChangePassword = false,
  });

  String? get tenantId => organizationId;

  String get fullName => '$firstName $lastName';
  
  String get displayName => fullName;
  
  bool get isAdmin => role == UserRole.admin;
  
  bool get isHR => role == UserRole.hr;
  
  bool get isManager => role == UserRole.manager;
  
  bool get isStudent => role == UserRole.student;

  Map<String, dynamic> toJson() => {
    'id': id,
    'email': email,
    'firstName': firstName,
    'lastName': lastName,
    'role': role.name,
    'status': status.name,
    'profilePicture': profilePicture,
    'phoneNumber': phoneNumber,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
    'twoFactorEnabled': twoFactorEnabled,
    'lastLoginAt': lastLoginAt?.toIso8601String(),
    'collegeName': collegeName,
    'rollNumber': rollNumber,
    'branch': branch,
    'organizationId': organizationId,
    'must_change_password': mustChangePassword,
  };

  factory User.fromJson(Map<String, dynamic> json) => User(
    id: json['id'],
    email: json['email'],
    firstName: json['firstName'],
    lastName: json['lastName'],
    role: UserRole.values.firstWhere((r) => r.name.toLowerCase() == json['role'].toString().toLowerCase(), orElse: () => UserRole.employee),
    status: UserStatus.values.firstWhere((s) => s.name.toLowerCase() == json['status'].toString().toLowerCase(), orElse: () => UserStatus.active),
    profilePicture: json['profilePicture'],
    phoneNumber: json['phoneNumber'],
    createdAt: DateTime.parse(json['createdAt']),
    updatedAt: DateTime.parse(json['updatedAt']),
    twoFactorEnabled: json['twoFactorEnabled'] ?? false,
    lastLoginAt: json['lastLoginAt'] != null ? DateTime.parse(json['lastLoginAt']) : null,
    collegeName: json['collegeName'],
    rollNumber: json['rollNumber'],
    branch: json['branch'],
    organizationId: json['organizationId'] ?? json['organization_id'] ?? json['tenantId'] ?? json['tenant_id'],
    mustChangePassword: json['must_change_password'] ?? false,
  );

  User copyWith({
    String? id,
    String? email,
    String? firstName,
    String? lastName,
    UserRole? role,
    UserStatus? status,
    String? profilePicture,
    String? phoneNumber,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? twoFactorEnabled,
    DateTime? lastLoginAt,
    String? collegeName,
    String? rollNumber,
    String? branch,
    String? organizationId,
    bool? mustChangePassword,
  }) => User(
    id: id ?? this.id,
    email: email ?? this.email,
    firstName: firstName ?? this.firstName,
    lastName: lastName ?? this.lastName,
    role: role ?? this.role,
    status: status ?? this.status,
    profilePicture: profilePicture ?? this.profilePicture,
    phoneNumber: phoneNumber ?? this.phoneNumber,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    twoFactorEnabled: twoFactorEnabled ?? this.twoFactorEnabled,
    lastLoginAt: lastLoginAt ?? this.lastLoginAt,
    collegeName: collegeName ?? this.collegeName,
    rollNumber: rollNumber ?? this.rollNumber,
    branch: branch ?? this.branch,
    organizationId: organizationId ?? this.organizationId,
    mustChangePassword: mustChangePassword ?? this.mustChangePassword,
  );
}
