// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'employee_json_serializable.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Employee _$EmployeeFromJson(Map<String, dynamic> json) => Employee(
      id: json['id'] as String,
      userId: json['userId'] as String,
      employeeId: json['employeeId'] as String,
      firstName: json['firstName'] as String,
      lastName: json['lastName'] as String,
      email: json['email'] as String,
      tenantId: json['tenantId'] as String?,
      phoneNumber: json['phoneNumber'] as String?,
      dateOfBirth: DateTime.parse(json['dateOfBirth'] as String),
      gender: json['gender'] as String,
      maritalStatus: $enumDecode(_$MaritalStatusEnumMap, json['maritalStatus']),
      address: json['address'] as String,
      city: json['city'] as String,
      state: json['state'] as String,
      postalCode: json['postalCode'] as String,
      country: json['country'] as String,
      department: json['department'] as String,
      designation: json['designation'] as String,
      managerId: json['managerId'] as String?,
      joiningDate: DateTime.parse(json['joiningDate'] as String),
      exitDate: json['exitDate'] == null
          ? null
          : DateTime.parse(json['exitDate'] as String),
      employmentType:
          $enumDecode(_$EmploymentTypeEnumMap, json['employmentType']),
      salary: (json['salary'] as num).toDouble(),
      profilePicture: json['profilePicture'] as String?,
      emergencyContactName: json['emergencyContactName'] as String?,
      emergencyContactPhone: json['emergencyContactPhone'] as String?,
      emergencyContactRelation: json['emergencyContactRelation'] as String?,
      bankAccountNumber: json['bankAccountNumber'] as String?,
      bankName: json['bankName'] as String?,
      bankBranch: json['bankBranch'] as String?,
      ifscCode: json['ifscCode'] as String?,
      panNumber: json['panNumber'] as String?,
      aadharNumber: json['aadharNumber'] as String?,
      pfNumber: json['pfNumber'] as String?,
      esiNumber: json['esiNumber'] as String?,
      bloodGroup: json['bloodGroup'] as String?,
      skills: (json['skills'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          const [],
      certifications: (json['certifications'] as List<dynamic>?)
              ?.map((e) => e as Map<String, dynamic>)
              .toList() ??
          const [],
      documents: (json['documents'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          const [],
      personalDetails:
          json['personalDetails'] as Map<String, dynamic>? ?? const {},
      performanceRating: (json['performanceRating'] as num?)?.toDouble(),
      dependents: (json['dependents'] as num?)?.toInt(),
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );

Map<String, dynamic> _$EmployeeToJson(Employee instance) => <String, dynamic>{
      'id': instance.id,
      'userId': instance.userId,
      'employeeId': instance.employeeId,
      'firstName': instance.firstName,
      'lastName': instance.lastName,
      'email': instance.email,
      'tenantId': instance.tenantId,
      'phoneNumber': instance.phoneNumber,
      'dateOfBirth': instance.dateOfBirth.toIso8601String(),
      'gender': instance.gender,
      'maritalStatus': _$MaritalStatusEnumMap[instance.maritalStatus]!,
      'address': instance.address,
      'city': instance.city,
      'state': instance.state,
      'postalCode': instance.postalCode,
      'country': instance.country,
      'department': instance.department,
      'designation': instance.designation,
      'managerId': instance.managerId,
      'joiningDate': instance.joiningDate.toIso8601String(),
      'exitDate': instance.exitDate?.toIso8601String(),
      'employmentType': _$EmploymentTypeEnumMap[instance.employmentType]!,
      'salary': instance.salary,
      'profilePicture': instance.profilePicture,
      'emergencyContactName': instance.emergencyContactName,
      'emergencyContactPhone': instance.emergencyContactPhone,
      'emergencyContactRelation': instance.emergencyContactRelation,
      'bankAccountNumber': instance.bankAccountNumber,
      'bankName': instance.bankName,
      'bankBranch': instance.bankBranch,
      'ifscCode': instance.ifscCode,
      'panNumber': instance.panNumber,
      'aadharNumber': instance.aadharNumber,
      'pfNumber': instance.pfNumber,
      'esiNumber': instance.esiNumber,
      'bloodGroup': instance.bloodGroup,
      'skills': instance.skills,
      'certifications': instance.certifications,
      'documents': instance.documents,
      'personalDetails': instance.personalDetails,
      'performanceRating': instance.performanceRating,
      'dependents': instance.dependents,
      'createdAt': instance.createdAt.toIso8601String(),
      'updatedAt': instance.updatedAt.toIso8601String(),
    };

const _$MaritalStatusEnumMap = {
  MaritalStatus.single: 'single',
  MaritalStatus.married: 'married',
  MaritalStatus.divorced: 'divorced',
  MaritalStatus.widowed: 'widowed',
};

const _$EmploymentTypeEnumMap = {
  EmploymentType.fullTime: 'fullTime',
  EmploymentType.partTime: 'partTime',
  EmploymentType.contract: 'contract',
  EmploymentType.intern: 'intern',
};
