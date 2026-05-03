class Employee {
  final String id;
  final String email;
  final String firstName;
  final String lastName;
  final String? position;
  final String? department;
  final String? phoneNumber;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? gender;
  final String? maritalStatus;
  final String? address;
  final String? city;
  final String? state;
  final String? postalCode;
  final String? country;
  final DateTime? dateOfBirth;
  final DateTime? joiningDate;
  final String? employmentType;
  final double? salary;
  final String? designation;
  final String? managerId;
  final String? emergencyContactName;
  final String? emergencyContactPhone;
  final String? emergencyContactRelation;

  Employee({
    required this.id,
    required this.email,
    required this.firstName,
    required this.lastName,
    this.position,
    this.department,
    this.phoneNumber,
    required this.createdAt,
    required this.updatedAt,
    this.gender,
    this.maritalStatus,
    this.address,
    this.city,
    this.state,
    this.postalCode,
    this.country,
    this.dateOfBirth,
    this.joiningDate,
    this.employmentType,
    this.salary,
    this.designation,
    this.managerId,
    this.emergencyContactName,
    this.emergencyContactPhone,
    this.emergencyContactRelation,
  });

  String get fullName => '$firstName $lastName';
}
