
import 'package:json_annotation/json_annotation.dart';

part 'employee_json_serializable.g.dart';

enum EmploymentType { fullTime, partTime, contract, intern }

enum MaritalStatus { single, married, divorced, widowed }

@JsonSerializable()
class Employee {
  final String id;
  final String userId;
  final String employeeId;
  final String firstName;
  final String lastName;
  final String email;
  final String? tenantId;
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
  final String? managerId;
  final DateTime joiningDate;
  final DateTime? exitDate;
  final EmploymentType employmentType;
  final double salary;
  final String? profilePicture;
  final String? emergencyContactName;
  final String? emergencyContactPhone;
  final String? emergencyContactRelation;
  final String? bankAccountNumber;
  final String? bankName;
  final String? bankBranch;
  final String? ifscCode;
  final String? panNumber;
  final String? aadharNumber;
  final String? pfNumber;
  final String? esiNumber;
  final String? bloodGroup;
  final List<String> skills;
  final List<Map<String, dynamic>> certifications;
  final List<String> documents;
  final Map<String, dynamic> personalDetails;
  final double? performanceRating;
  final int? dependents;
  final DateTime createdAt;
  final DateTime updatedAt;

  Employee({
    required this.id,
    required this.userId,
    required this.employeeId,
    required this.firstName,
    required this.lastName,
    required this.email,
    this.tenantId,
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
    this.managerId,
    required this.joiningDate,
    this.exitDate,
    required this.employmentType,
    required this.salary,
    this.profilePicture,
    this.emergencyContactName,
    this.emergencyContactPhone,
    this.emergencyContactRelation,
    this.bankAccountNumber,
    this.bankName,
    this.bankBranch,
    this.ifscCode,
    this.panNumber,
    this.aadharNumber,
    this.pfNumber,
    this.esiNumber,
    this.bloodGroup,
    this.skills = const [],
    this.certifications = const [],
    this.documents = const [],
    this.personalDetails = const {},
    this.performanceRating,
    this.dependents,
    required this.createdAt,
    required this.updatedAt,
  });

  String get fullName => '$firstName $lastName';
  
  bool get isActive => exitDate == null;
  
  int get experienceYears {
    final endDate = exitDate ?? DateTime.now();
    return endDate.difference(joiningDate).inDays ~/ 365;
  }

  factory Employee.fromJson(Map<String, dynamic> json) => _$EmployeeFromJson(json);
  Map<String, dynamic> toJson() => _$EmployeeToJson(this);

  Employee copyWith({
    String? id,
    String? userId,
    String? employeeId,
    String? firstName,
    String? lastName,
    String? email,
    String? tenantId,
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
    String? managerId,
    DateTime? joiningDate,
    DateTime? exitDate,
    EmploymentType? employmentType,
    double? salary,
    String? profilePicture,
    String? emergencyContactName,
    String? emergencyContactPhone,
    String? emergencyContactRelation,
    String? bankAccountNumber,
    String? bankName,
    String? bankBranch,
    String? ifscCode,
    String? panNumber,
    String? aadharNumber,
    String? pfNumber,
    String? esiNumber,
    String? bloodGroup,
    List<String>? skills,
    List<Map<String, dynamic>>? certifications,
    List<String>? documents,
    Map<String, dynamic>? personalDetails,
    double? performanceRating,
    int? dependents,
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
      tenantId: tenantId ?? this.tenantId,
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
      managerId: managerId ?? this.managerId,
      joiningDate: joiningDate ?? this.joiningDate,
      exitDate: exitDate ?? this.exitDate,
      employmentType: employmentType ?? this.employmentType,
      salary: salary ?? this.salary,
      profilePicture: profilePicture ?? this.profilePicture,
      emergencyContactName: emergencyContactName ?? this.emergencyContactName,
      emergencyContactPhone: emergencyContactPhone ?? this.emergencyContactPhone,
      emergencyContactRelation: emergencyContactRelation ?? this.emergencyContactRelation,
      bankAccountNumber: bankAccountNumber ?? this.bankAccountNumber,
      bankName: bankName ?? this.bankName,
      bankBranch: bankBranch ?? this.bankBranch,
      ifscCode: ifscCode ?? this.ifscCode,
      panNumber: panNumber ?? this.panNumber,
      aadharNumber: aadharNumber ?? this.aadharNumber,
      pfNumber: pfNumber ?? this.pfNumber,
      esiNumber: esiNumber ?? this.esiNumber,
      bloodGroup: bloodGroup ?? this.bloodGroup,
      skills: skills ?? this.skills,
      certifications: certifications ?? this.certifications,
      documents: documents ?? this.documents,
      personalDetails: personalDetails ?? this.personalDetails,
      performanceRating: performanceRating ?? this.performanceRating,
      dependents: dependents ?? this.dependents,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
