import 'package:flutter/material.dart';
import 'package:hr360/screens/employees/employee_details_screen.dart';
import 'package:hr360/services/employee_service.dart';
import 'package:hr360/models/employee_json_serializable.dart';

class EmployeesScreen extends StatefulWidget {
  const EmployeesScreen({super.key});

  @override
  State<EmployeesScreen> createState() => _EmployeesScreenState();
}

class _EmployeesScreenState extends State<EmployeesScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedDepartment = 'All';
  String _selectedStatus = 'All';
  List<Employee> _allEmployees = [];
  List<Employee> _filteredEmployees = [];
  bool _isLoading = true;
  String? _errorMessage;

  final EmployeeService _employeeService = EmployeeService();

  final List<String> departments = ['All', 'Engineering', 'HR', 'Sales', 'Marketing', 'Finance'];
  final List<String> statuses = ['All', 'Active', 'Inactive', 'On Leave'];

  @override
  void initState() {
    super.initState();
    _loadEmployees();
  }

  Future<void> _loadEmployees() async {
    try {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });

      final employees = await _employeeService.getEmployees();

      setState(() {
        _allEmployees = employees;
        _filteredEmployees = List.from(employees);
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to load employees: $e';
        _isLoading = false;
      });
    }
  }

  void _filterEmployees() {
    final query = _searchController.text.toLowerCase();

    setState(() {
      _filteredEmployees = _allEmployees.where((employee) {
        final matchesSearch = query.isEmpty ||
            employee.fullName.toLowerCase().contains(query) ||
            employee.email.toLowerCase().contains(query) ||
            employee.designation.toLowerCase().contains(query) ||
            employee.department.toLowerCase().contains(query);

        final matchesDepartment = _selectedDepartment == 'All' ||
            employee.department == _selectedDepartment;

        // For now, assume all employees are active since Employee model doesn't have status
        final matchesStatus = _selectedStatus == 'All' || _selectedStatus == 'Active';

        return matchesSearch && matchesDepartment && matchesStatus;
      }).toList();
    });
  }

  void _navigateToEmployeeDetails(Employee employee) {
    // Convert Employee object to Map<String, String> for EmployeeDetailsScreen
    final employeeMap = {
      'id': employee.employeeId,
      'name': employee.fullName,
      'email': employee.email,
      'phone': employee.phoneNumber ?? '',
      'designation': employee.designation,
      'department': employee.department,
      'status': 'Active', // Default status since Employee model doesn't have status
      'joiningDate': employee.joiningDate.toString(),
      'salary': employee.salary.toString(),
    };

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EmployeeDetailsScreen(employee: employeeMap),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Search and Filters
        Container(
          padding: const EdgeInsets.all(16),
          color: Theme.of(context).cardColor,
          child: Column(
            children: [
              TextField(
                controller: _searchController,
                decoration: const InputDecoration(
                  hintText: 'Search employees...',
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(),
                ),
                onChanged: (value) {
                  _filterEmployees();
                },
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _selectedDepartment,
                      decoration: const InputDecoration(
                        labelText: 'Department',
                        border: OutlineInputBorder(),
                      ),
                      items: departments.map((dept) => DropdownMenuItem(
                        value: dept,
                        child: Text(dept),
                      )).toList(),
                      onChanged: (value) {
                        setState(() => _selectedDepartment = value!);
                        _filterEmployees();
                      },
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _selectedStatus,
                      decoration: const InputDecoration(
                        labelText: 'Status',
                        border: OutlineInputBorder(),
                      ),
                      items: statuses.map((status) => DropdownMenuItem(
                        value: status,
                        child: Text(status),
                      )).toList(),
                      onChanged: (value) {
                        setState(() => _selectedStatus = value!);
                        _filterEmployees();
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        // Employee List
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _errorMessage != null
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(_errorMessage!),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: _loadEmployees,
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    )
                  : _filteredEmployees.isEmpty
                      ? const Center(child: Text('No employees found'))
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _filteredEmployees.length,
                          itemBuilder: (context, index) {
                            final employee = _filteredEmployees[index];
                            return Card(
                              margin: const EdgeInsets.only(bottom: 12),
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: Theme.of(context).primaryColor,
                                  child: Text(
                                    employee.firstName[0].toUpperCase(),
                                    style: const TextStyle(color: Colors.white),
                                  ),
                                ),
                                title: Text(employee.fullName),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(employee.designation),
                                    Text(
                                      employee.department,
                                      style: TextStyle(color: Colors.grey[600]),
                                    ),
                                  ],
                                ),
                                trailing: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: Colors.green, // Assume active for now
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: const Text(
                                        'Active',
                                        style: TextStyle(color: Colors.white, fontSize: 12),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'ID: ${employee.employeeId}',
                                      style: TextStyle(fontSize: 10, color: Colors.grey[600]),
                                    ),
                                  ],
                                ),
                                onTap: () {
                                  _navigateToEmployeeDetails(employee);
                                },
                              ),
                            );
                          },
                        ),
        ),
      ],
    );
  }


}
