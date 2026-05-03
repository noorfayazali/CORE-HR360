import 'package:json_annotation/json_annotation.dart';

part 'employee_json_serializable_fixed.g.dart';

@JsonSerializable()
class Employee {
  final String id;
  final String userId;
  final String employeeId;
  final String firstName;
  final String lastName;
  final String email;
  final String? phoneNumber;
  final DateTime dateOfBirth;
  final String gender;
  final MaritalStatus maritalStatus;
  final String address;
  final String city;
  final String state;
  final String postalCode;
  final String country;
  final String department;
  final String designation;
  final DateTime joiningDate;
  final EmploymentType employmentType;
  final double salary;
  final DateTime createdAt;
  final DateTime updatedAt;

  Employee({
    required this.id,
    required this.userId,
    required this.employeeId,
    required this.firstName,
    required this.lastName,
    required this.email,
    this.phoneNumber,
    required this.dateOfBirth,
    required this.gender,
    required this.maritalStatus,
    required this.address,
    required this.city,
    required this.state,
    required this.postalCode,
    required this.country,
    required this.department,
    required this.designation,
    required this.joiningDate,
    required this.employmentType,
    required this.salary,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Employee.fromJson(Map<String, dynamic> json) => _$EmployeeFromJson(json);
  Map<String, dynamic> toJson() => _$EmployeeToJson(this);

  String get fullName => '$firstName $lastName';

  Employee copyWith({
    String? id,
    String? userId,
    String? employeeId,
    String? firstName,
    String? lastName,
    String? email,
    String? phoneNumber,
    DateTime? dateOfBirth,
    String? gender,
    MaritalStatus? maritalStatus,
    String? address,
    String? city,
    String? state,
    String? postalCode,
    String? country,
    String? department,
    String? designation,
    DateTime? joiningDate,
    EmploymentType? employmentType,
    double? salary,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Employee(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      employeeId: employeeId ?? this.employeeId,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      email: email ?? this.email,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      gender: gender ?? this.gender,
      maritalStatus: maritalStatus ?? this.maritalStatus,
      address: address ?? this.address,
      city: city ?? this.city,
      state: state ?? this.state,
      postalCode: postalCode ?? this.postalCode,
      country: country ?? this.country,
      department: department ?? this.department,
      designation: designation ?? this.designation,
      joiningDate: joiningDate ?? this.joiningDate,
      employmentType: employmentType ?? this.employmentType,
      salary: salary ?? this.salary,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

enum MaritalStatus {
  single,
  married,
  divorced,
  widowed
}

enum EmploymentType {
  fullTime,
  partTime,
  contract,
  internship
}
