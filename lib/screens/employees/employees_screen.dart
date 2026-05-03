import 'package:flutter/material.dart';
import 'package:hr360/services/unified_database_service.dart';
import 'package:hr360/screens/employees/add_employee_screen.dart';
import 'package:hr360/screens/employees/employee_details_screen.dart';
import 'package:hr360/services/employee_service.dart';

class EmployeesScreen extends StatefulWidget {
  const EmployeesScreen({super.key});

  @override
  State<EmployeesScreen> createState() => _EmployeesScreenState();
}

class _EmployeesScreenState extends State<EmployeesScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _departmentFilter = 'All';
  String _statusFilter = 'All';

  final List<String> _departments = [
    'All',
    'IT',
    'HR',
    'Finance',
    'Marketing',
    'Operations',
    'Sales'
  ];

  final List<String> _statuses = [
    'All',
    'Active',
    'Inactive',
    'On Leave',
    'Terminated'
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> _filterEmployees(List<Map<String, dynamic>> employees) {
    return employees.where((employee) {
      final name = '${employee['firstName']} ${employee['lastName']}'.toLowerCase();
      final department = employee['department']?.toString() ?? '';
      final status = employee['status']?.toString() ?? 'Active';

      final matchesSearch = name.contains(_searchQuery.toLowerCase()) ||
          (employee['email']?.toString().toLowerCase().contains(_searchQuery.toLowerCase()) ?? false);

      final matchesDepartment = _departmentFilter == 'All' || department == _departmentFilter;
      final matchesStatus = _statusFilter == 'All' || status == _statusFilter;

      return matchesSearch && matchesDepartment && matchesStatus;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final databaseService = UnifiedDatabaseService();
    final employeeService = EmployeeService();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Employee Hub'),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: _showFilterDialog,
          ),
        ],
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: employeeService.getEmployees().then((_) => databaseService.getAllEmployees()),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Text('Error loading employees: ${snapshot.error}'),
            );
          }

          final employees = snapshot.data ?? [];
          final filteredEmployees = _filterEmployees(employees);

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search employees...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                              setState(() {
                                _searchQuery = '';
                              });
                            },
                          )
                        : null,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12.0),
                    ),
                  ),
                  onChanged: (value) {
                    setState(() {
                      _searchQuery = value;
                    });
                  },
                ),
              ),
              if (_departmentFilter != 'All' || _statusFilter != 'All')
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Row(
                    children: [
                      if (_departmentFilter != 'All')
                        Chip(
                          label: Text('Dept: $_departmentFilter'),
                          onDeleted: () {
                            setState(() {
                              _departmentFilter = 'All';
                            });
                          },
                        ),
                      const SizedBox(width: 8),
                      if (_statusFilter != 'All')
                        Chip(
                          label: Text('Status: $_statusFilter'),
                          onDeleted: () {
                            setState(() {
                              _statusFilter = 'All';
                            });
                          },
                        ),
                    ],
                  ),
                ),
              Expanded(
                child: filteredEmployees.isEmpty
                    ? const Center(
                        child: Text(
                          'No employees found',
                          style: TextStyle(fontSize: 18, color: Colors.grey),
                        ),
                      )
                    : ListView.builder(
                        itemCount: filteredEmployees.length,
                        itemBuilder: (context, index) {
                          final employee = filteredEmployees[index];
                          return EmployeeCard(employee: employee);
                        },
                      ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          try {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const AddEmployeeScreen(),
              ),
            );
          } catch (e, stack) {
            debugPrint('Error navigating to AddEmployeeScreen: $e');
            debugPrint(stack.toString());
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Error opening Add Employee: $e')),
            );
          }
        },
        heroTag: 'employees_screen_fab',
        child: const Icon(Icons.add),
      ),
    );
  }

  void _showFilterDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Filter Employees'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: _departmentFilter,
                items: _departments.map((dept) {
                  return DropdownMenuItem(
                    value: dept,
                    child: Text(dept),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _departmentFilter = value!;
                  });
                  Navigator.pop(context);
                },
                decoration: const InputDecoration(
                  labelText: 'Department',
                ),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _statusFilter,
                items: _statuses.map((status) {
                  return DropdownMenuItem(
                    value: status,
                    child: Text(status),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _statusFilter = value!;
                  });
                  Navigator.pop(context);
                },
                decoration: const InputDecoration(
                  labelText: 'Status',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                setState(() {
                  _departmentFilter = 'All';
                  _statusFilter = 'All';
                });
                Navigator.pop(context);
              },
              child: const Text('Clear All'),
            ),
          ],
        );
      },
    );
  }
}

class EmployeeCard extends StatelessWidget {
  final Map<String, dynamic> employee;

  const EmployeeCard({super.key, required this.employee});

  @override
  Widget build(BuildContext context) {
    final firstName = employee['firstName'] ?? '';
    final lastName = employee['lastName'] ?? '';
    final email = employee['email'] ?? '';
    final department = employee['department'] ?? 'No Department';
    final designation = employee['designation'] ?? 'No Designation';
    final status = employee['status'] ?? 'Active';

    Color statusColor = Colors.green;
    if (status == 'Inactive') statusColor = Colors.grey;
    if (status == 'On Leave') statusColor = Colors.orange;
    if (status == 'Terminated') statusColor = Colors.red;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Colors.blue,
          child: Text(
            '${firstName[0]}${lastName[0]}'.toUpperCase(),
            style: const TextStyle(color: Colors.white),
          ),
        ),
        title: Text('$firstName $lastName'),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(designation),
            Text(department),
            Text(email),
            const SizedBox(height: 4),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.1 * 255),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    status,
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () {
          final Map<String, String> stringEmployee = {};
          employee.forEach((key, value) {
            stringEmployee[key] = value?.toString() ?? '';
          });
          
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => EmployeeDetailsScreen(employee: stringEmployee),
            ),
          );
        },
      ),
    );
  }
}
