
import 'package:uuid/uuid.dart';

class SalaryStructure {
  final String id;
  final String employeeId;
  final double basicSalary;
  final double hra;
  final double da;
  final double specialAllowance;
  final double pfDeduction;
  final double professionalTax;
  final double otherDeductions;
  final DateTime effectiveDate;
  final DateTime createdAt;
  final DateTime updatedAt;

  SalaryStructure({
    required this.id,
    required this.employeeId,
    required this.basicSalary,
    required this.hra,
    required this.da,
    required this.specialAllowance,
    required this.pfDeduction,
    required this.professionalTax,
    required this.otherDeductions,
    required this.effectiveDate,
    required this.createdAt,
    required this.updatedAt,
  });
  
  double get grossSalary => basicSalary + hra + da + specialAllowance;
  double get totalDeductions => pfDeduction + professionalTax + otherDeductions;
  double get netSalary => grossSalary - totalDeductions;

  factory SalaryStructure.create({
    required String employeeId,
    required double basicSalary,
    double hra = 0.0,
    double da = 0.0,
    double specialAllowance = 0.0,
    double pfDeduction = 0.0,
    double professionalTax = 0.0,
    double otherDeductions = 0.0,
    required DateTime effectiveDate,
  }) {
    final now = DateTime.now();
    return SalaryStructure(
      id: const Uuid().v4(),
      employeeId: employeeId,
      basicSalary: basicSalary,
      hra: hra,
      da: da,
      specialAllowance: specialAllowance,
      pfDeduction: pfDeduction,
      professionalTax: professionalTax,
      otherDeductions: otherDeductions,
      effectiveDate: effectiveDate,
      createdAt: now,
      updatedAt: now,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'employeeId': employeeId,
      'basicSalary': basicSalary,
      'hra': hra,
      'da': da,
      'specialAllowance': specialAllowance,
      'pfDeduction': pfDeduction,
      'professionalTax': professionalTax,
      'otherDeductions': otherDeductions,
      'effectiveDate': effectiveDate.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory SalaryStructure.fromJson(Map<String, dynamic> json) {
    return SalaryStructure(
      id: json['id'],
      employeeId: json['employeeId'],
      basicSalary: json['basicSalary'],
      hra: json['hra'],
      da: json['da'],
      specialAllowance: json['specialAllowance'],
      pfDeduction: json['pfDeduction'],
      professionalTax: json['professionalTax'],
      otherDeductions: json['otherDeductions'],
      effectiveDate: DateTime.parse(json['effectiveDate']),
      createdAt: DateTime.parse(json['createdAt']),
      updatedAt: DateTime.parse(json['updatedAt']),
    );
  }
}
