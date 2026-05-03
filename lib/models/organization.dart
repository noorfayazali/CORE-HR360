


class Company {
  final String id;
  final String name;
  final String registrationNumber; // Tax ID / EIN
  final String domain;
  final String? logoUrl;
  final Map<String, dynamic> settings; // JSON for configs (fiscal year, currencies)
  final DateTime createdAt;
  final DateTime updatedAt;

  Company({
    required this.id,
    required this.name,
    required this.registrationNumber,
    required this.domain,
    this.logoUrl,
    required this.settings,
    required this.createdAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'registrationNumber': registrationNumber,
    'domain': domain,
    'logoUrl': logoUrl,
    'settings': settings.toString(), // Simple serialization for SQLite
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory Company.fromJson(Map<String, dynamic> json) => Company(
    id: json['id'],
    name: json['name'],
    registrationNumber: json['registrationNumber'],
    domain: json['domain'],
    logoUrl: json['logoUrl'],
    settings: json['settings'] is String ? {} : json['settings'] ?? {}, // Needs proper parsing if stringified
    createdAt: DateTime.parse(json['createdAt']),
    updatedAt: DateTime.parse(json['updatedAt']),
  );
}

class Branch {
  final String id;
  final String tenantId;
  final String name;
  final String address;
  final String city;
  final String country;
  final String timezone;
  final DateTime createdAt;

  Branch({
    required this.id,
    required this.tenantId,
    required this.name,
    required this.address,
    required this.city,
    required this.country,
    required this.timezone,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'tenantId': tenantId,
    'name': name,
    'address': address,
    'city': city,
    'country': country,
    'timezone': timezone,
    'createdAt': createdAt.toIso8601String(),
  };

  factory Branch.fromJson(Map<String, dynamic> json) => Branch(
    id: json['id'],
    tenantId: json['tenantId'] ?? json['companyId'], // Fallback for backward compatibility
    name: json['name'],
    address: json['address'],
    city: json['city'],
    country: json['country'],
    timezone: json['timezone'],
    createdAt: DateTime.parse(json['createdAt']),
  );
}

class Department {
  final String id;
  final String branchId;
  final String name;
  final String? headOfDepartmentId;
  final DateTime createdAt;

  Department({
    required this.id,
    required this.branchId,
    required this.name,
    this.headOfDepartmentId,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'branchId': branchId,
    'name': name,
    'headOfDepartmentId': headOfDepartmentId,
    'createdAt': createdAt.toIso8601String(),
  };

  factory Department.fromJson(Map<String, dynamic> json) => Department(
    id: json['id'],
    branchId: json['branchId'],
    name: json['name'],
    headOfDepartmentId: json['headOfDepartmentId'],
    createdAt: DateTime.parse(json['createdAt']),
  );
}
