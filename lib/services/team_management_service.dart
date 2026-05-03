import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:hr360/models/employee_json_serializable.dart';
import 'package:hr360/services/database_service.dart';
import 'package:hr360/utils/logger.dart';
import 'package:hr360/services/employee_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class TeamManagementService {
  final DatabaseService _databaseService = DatabaseService();
  final EmployeeService _employeeService = EmployeeService();

  Future<void> initialize() async {
    // Initialize if needed
  }

  /// Get all employees under a specific manager
  Future<List<Employee>> getTeamMembers(String managerId) async {
    try {
      if (kIsWeb) {
        final prefs = await SharedPreferences.getInstance();
        final employeesJson = prefs.getStringList('employees') ?? [];
        final employees = employeesJson
            .map((e) => Employee.fromJson(jsonDecode(e) as Map<String, dynamic>))
            .toList();
        return employees.where((emp) => emp.managerId == managerId).toList();
      } else {
        final result = await _databaseService.db.query(
          'employees',
          where: 'managerId = ?',
          whereArgs: [managerId],
        );
        return result.map((e) => Employee.fromJson(e)).toList();
      }
    } catch (e) {
      Logger.error('Error getting team members: $e');
      return [];
    }
  }

  /// Get all HR managers (Admin and HR roles)
  Future<List<Employee>> getHRManagers() async {
    try {
      final allEmployees = await _employeeService.getEmployees();

      // Filter employees with HR or Admin roles
      // Note: We need to get user roles from auth service or join with users table
      final hrEmployees = <Employee>[];

      for (final employee in allEmployees) {
        // For now, we'll assume HR employees have specific designations
        // This should be enhanced to check actual user roles
        if (_isHRDesignation(employee.designation)) {
          hrEmployees.add(employee);
        }
      }

      return hrEmployees;
    } catch (e) {
      Logger.error('Error getting HR managers: $e');
      return [];
    }
  }

  /// Get the direct manager of an employee
  Future<Employee?> getEmployeeManager(String employeeId) async {
    try {
      final employee = await _employeeService.getEmployeeById(employeeId);
      if (employee?.managerId != null) {
        return await _employeeService.getEmployeeById(employee!.managerId!);
      }
      return null;
    } catch (e) {
      Logger.error('Error getting employee manager: $e');
      return null;
    }
  }

  /// Get all approvers for a leave request (HR managers + direct manager if exists)
  Future<List<Employee>> getLeaveApprovers(String employeeId) async {
    try {
      final approvers = <Employee>[];

      // Get HR managers
      final hrManagers = await getHRManagers();
      approvers.addAll(hrManagers);

      // Get direct manager if exists
      final manager = await getEmployeeManager(employeeId);
      if (manager != null) {
        // Avoid duplicates
        if (!approvers.any((emp) => emp.id == manager.id)) {
          approvers.add(manager);
        }
      }

      return approvers;
    } catch (e) {
      Logger.error('Error getting leave approvers: $e');
      return [];
    }
  }

  /// Get the complete team hierarchy under a manager
  Future<List<Employee>> getTeamHierarchy(String managerId) async {
    try {
      final directReports = await getTeamMembers(managerId);
      final allTeamMembers = <Employee>[...directReports];

      // Recursively get sub-team members
      for (final employee in directReports) {
        final subTeam = await getTeamHierarchy(employee.id);
        allTeamMembers.addAll(subTeam);
      }

      return allTeamMembers;
    } catch (e) {
      Logger.error('Error getting team hierarchy: $e');
      return [];
    }
  }

  /// Check if an employee is a manager (has team members)
  Future<bool> isManager(String employeeId) async {
    try {
      final teamMembers = await getTeamMembers(employeeId);
      return teamMembers.isNotEmpty;
    } catch (e) {
      Logger.error('Error checking if employee is manager: $e');
      return false;
    }
  }

  /// Get all managers in the organization
  Future<List<Employee>> getAllManagers() async {
    try {
      final allEmployees = await _employeeService.getEmployees();
      final managers = <Employee>[];

      for (final employee in allEmployees) {
        if (await isManager(employee.id)) {
          managers.add(employee);
        }
      }

      return managers;
    } catch (e) {
      Logger.error('Error getting all managers: $e');
      return [];
    }
  }

  /// Helper method to determine if a designation indicates HR role
  bool _isHRDesignation(String designation) {
    final hrDesignations = [
      'hr manager',
      'hr executive',
      'hr officer',
      'human resources manager',
      'human resources executive',
      'human resources officer',
      'hr director',
      'hr specialist',
    ];

    return hrDesignations.any((hr) =>
        designation.toLowerCase().contains(hr.toLowerCase()));
  }
}
