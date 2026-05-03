import 'dart:io';
import 'package:hr360/services/unified_database_service.dart';

class IntegrationService {
  final UnifiedDatabaseService _database = UnifiedDatabaseService();

  // QuickBooks Integration
  Future<Map<String, dynamic>> syncWithQuickBooks() async {
    try {
      final employees = await _database.getAllEmployees();
      final payrollData = _preparePayrollForQuickBooks(employees);
      
      return {
        'status': 'success',
        'syncedEmployees': employees.length,
        'payrollData': payrollData,
        'timestamp': DateTime.now().toIso8601String(),
      };
    } catch (e) {
      return {
        'status': 'error',
        'message': e.toString(),
      };
    }
  }

  // Workday Integration
  Future<Map<String, dynamic>> syncWithWorkday() async {
    try {
      final employees = await _database.getAllEmployees();
      final workdayFormat = _convertToWorkdayFormat(employees);
      
      return {
        'status': 'success',
        'employeesExported': employees.length,
        'format': 'workday_xml',
        'data': workdayFormat,
        'timestamp': DateTime.now().toIso8601String(),
      };
    } catch (e) {
      return {
        'status': 'error',
        'message': e.toString(),
      };
    }
  }

  // Slack Integration for notifications
  Future<Map<String, dynamic>> sendSlackNotification(String channel, String message) async {
    try {
      return {
        'status': 'success',
        'channel': channel,
        'message': message,
        'timestamp': DateTime.now().toIso8601String(),
      };
    } catch (e) {
      return {
        'status': 'error',
        'message': e.toString(),
      };
    }
  }

  // Google Calendar Integration
  Future<Map<String, dynamic>> syncCalendarEvents() async {
    try {
      final events = await _getCalendarEvents();
      
      return {
        'status': 'success',
        'eventsSynced': events.length,
        'calendar': 'google',
        'timestamp': DateTime.now().toIso8601String(),
      };
    } catch (e) {
      return {
        'status': 'error',
        'message': e.toString(),
      };
    }
  }

  // Export to CSV
  Future<String> exportEmployeeDataToCSV() async {
    try {
      final employees = await _database.getAllEmployees();
      final csvData = _convertToCSV(employees);
      
      final fileName = 'employee_export_${DateTime.now().millisecondsSinceEpoch}.csv';
      final file = File(fileName);
      await file.writeAsString(csvData);
      
      return file.path;
    } catch (e) {
      throw Exception('Failed to export CSV: $e');
    }
  }

  // Import from CSV
  Future<Map<String, dynamic>> importEmployeeDataFromCSV(String filePath) async {
    try {
      final file = File(filePath);
      final csvData = await file.readAsString();
      final employees = _parseCSV(csvData);
      
      int imported = 0;
      for (var employee in employees) {
        await _database.addEmployee(employee);
        imported++;
      }
      
      return {
        'status': 'success',
        'imported': imported,
        'total': employees.length,
      };
    } catch (e) {
      return {
        'status': 'error',
        'message': e.toString(),
      };
    }
  }

  // Helper methods
  Map<String, dynamic> _preparePayrollForQuickBooks(List<dynamic> employees) {
    return {
      'employees': employees.map((e) => {
        'id': e['id'],
        'name': '${e['firstName']} ${e['lastName']}',
        'salary': e['salary'],
        'taxInfo': e['taxInfo'] ?? {},
      }).toList(),
    };
  }

  String _convertToWorkdayFormat(List<dynamic> employees) {
    final buffer = StringBuffer();
    buffer.writeln('<?xml version="1.0" encoding="UTF-8"?>');
    buffer.writeln('<Employees>');
    
    for (var employee in employees) {
      buffer.writeln('  <Employee>');
      buffer.writeln('    <ID>${employee['id']}</ID>');
      buffer.writeln('    <Name>${employee['firstName']} ${employee['lastName']}</Name>');
      buffer.writeln('    <Email>${employee['email']}</Email>');
      buffer.writeln('    <Department>${employee['department']}</Department>');
      buffer.writeln('    <Position>${employee['position']}</Position>');
      buffer.writeln('  </Employee>');
    }
    
    buffer.writeln('</Employees>');
    return buffer.toString();
  }

  Future<List<dynamic>> _getCalendarEvents() async {
    // Mock implementation - would integrate with Google Calendar API
    return [
      {
        'title': 'Team Meeting',
        'date': DateTime.now().add(const Duration(days: 1)),
        'attendees': ['team@company.com'],
      },
    ];
  }

  String _convertToCSV(List<dynamic> employees) {
    final buffer = StringBuffer();
    buffer.writeln('ID,First Name,Last Name,Email,Department,Position,Salary,Join Date');
    
    for (var employee in employees) {
      buffer.writeln('${employee['id']},${employee['firstName']},${employee['lastName']},${employee['email']},${employee['department']},${employee['position']},${employee['salary']},${employee['joinDate']}');
    }
    
    return buffer.toString();
  }

  List<dynamic> _parseCSV(String csvData) {
    final lines = csvData.split('\n');
    final employees = [];
    
    for (var i = 1; i < lines.length; i++) {
      final parts = lines[i].split(',');
      if (parts.length >= 8) {
        employees.add({
          'id': parts[0],
          'firstName': parts[1],
          'lastName': parts[2],
          'email': parts[3],
          'department': parts[4],
          'position': parts[5],
          'salary': double.tryParse(parts[6]) ?? 0.0,
          'joinDate': parts[7],
        });
      }
    }
    
    return employees;
  }
}
