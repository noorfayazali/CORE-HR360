import 'package:hr360/models/employee_json_serializable.dart';
import 'package:hr360/services/employee_service.dart';
import 'package:hr360/services/payroll_service.dart';
import 'package:hr360/services/recruitment_service.dart';
import 'package:uuid/uuid.dart';

class RecruitmentEmployeeService {
  final EmployeeService _employeeService = EmployeeService();
  final PayrollService _payrollService = PayrollService();
  final RecruitmentService _recruitmentService = RecruitmentService();
  final Uuid _uuid = const Uuid();

  Future<Map<String, dynamic>> completeRecruitment({
    required String recruitmentId,
    required Map<String, dynamic> employeeData,
    required Map<String, dynamic> payrollData,
  }) async {
    try {
      // Step 1: Create employee from recruitment data
      final employee = Employee(
        id: _uuid.v4(),
        userId: _uuid.v4(),
        employeeId: 'EMP-${DateTime.now().millisecondsSinceEpoch}',
        firstName: employeeData['firstName'],
        lastName: employeeData['lastName'],
        email: employeeData['email'],
        department: employeeData['department'],
        designation: employeeData['designation'],
        joiningDate: DateTime.now(),
        employmentType: EmploymentType.fullTime,
        salary: payrollData['salary'] ?? 0.0,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        dateOfBirth: employeeData['dateOfBirth'] ?? DateTime.now(),
        gender: employeeData['gender'] ?? 'Not specified',
        maritalStatus: MaritalStatus.single,
        address: employeeData['address'] ?? '',
        city: employeeData['city'] ?? '',
        state: employeeData['state'] ?? '',
        postalCode: employeeData['postalCode'] ?? '',
        country: employeeData['country'] ?? '',
      );

      // Step 2: Save employee
      final employeeResult = await _employeeService.addEmployee(employee);
      if (employeeResult == -1) {
        throw Exception('Failed to save employee');
      }

      // Step 3: Create initial payroll record
      await _payrollService.addPayrollRecord(
        employeeId: employee.id,
        salary: payrollData['salary'] ?? 0.0,
        bonuses: payrollData['bonuses'] ?? 0.0,
        deductions: payrollData['deductions'] ?? 0.0,
        netPay: payrollData['netPay'] ?? (payrollData['salary'] ?? 0.0),
        payPeriodStart: DateTime.now(),
        payPeriodEnd: DateTime.now().add(const Duration(days: 30)),
        paymentDate: DateTime.now().add(const Duration(days: 30)),
      );

      // Step 4: Update recruitment status
      await _recruitmentService.addRecruitmentRecord(
        position: employeeData['designation'],
        department: employeeData['department'],
        jobDescription: 'Recruited through HR360 system',
        requirements: 'Successfully completed recruitment process',
        status: 'completed',
      );

      return {
        'success': true,
        'employeeId': employee.id,
        'message': 'Employee successfully recruited and payroll initialized',
      };
    } catch (e) {
      return {
        'success': false,
        'error': e.toString(),
      };
    }
  }

  Future<Map<String, dynamic>> validateRecruitmentData({
    required Map<String, dynamic> employeeData,
    required Map<String, dynamic> payrollData,
  }) async {
    final errors = <String>[];

    // Validate employee data
    if (employeeData['firstName']?.isEmpty ?? true) {
      errors.add('First name is required');
    }
    if (employeeData['lastName']?.isEmpty ?? true) {
      errors.add('Last name is required');
    }
    if (employeeData['email']?.isEmpty ?? true) {
      errors.add('Email is required');
    }
    if (employeeData['department']?.isEmpty ?? true) {
      errors.add('Department is required');
    }
    if (employeeData['designation']?.isEmpty ?? true) {
      errors.add('Designation is required');
    }

    // Validate payroll data
    if (payrollData['salary'] == null || payrollData['salary'] < 0) {
      errors.add('Valid salary is required');
    }

    return {
      'valid': errors.isEmpty,
      'errors': errors,
    };
  }
}
