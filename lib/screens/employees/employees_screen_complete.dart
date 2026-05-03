import 'package:flutter/material.dart';
import 'package:hr360/screens/employees/employee_details_screen.dart';

class EmployeesScreen extends StatefulWidget {
  const EmployeesScreen({super.key});

  @override
  State<EmployeesScreen> createState() => _EmployeesScreenState();
}

class _EmployeesScreenState extends State<EmployeesScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedDepartment = 'All';
  String _selectedStatus = 'All';
  List<Map<String, String>> _filteredEmployees = [];

  final List<String> departments = ['All', 'Engineering', 'HR', 'Sales', 'Marketing', 'Finance'];
  final List<String> statuses = ['All', 'Active', 'Inactive', 'On Leave'];

  @override
  void initState() {
    super.initState();
    _filteredEmployees = List.from(_mockEmployees);
  }

  void _filterEmployees() {
    final query = _searchController.text.toLowerCase();
    
    setState(() {
      _filteredEmployees = _mockEmployees.where((employee) {
        final matchesSearch = query.isEmpty || 
            employee['name']!.toLowerCase().contains(query) ||
            employee['email']!.toLowerCase().contains(query) ||
            employee['designation']!.toLowerCase().contains(query) ||
            employee['department']!.toLowerCase().contains(query);
        
        final matchesDepartment = _selectedDepartment == 'All' || 
            employee['department'] == _selectedDepartment;
        
        final matchesStatus = _selectedStatus == 'All' || 
            employee['status'] == _selectedStatus;
        
        return matchesSearch && matchesDepartment && matchesStatus;
      }).toList();
    });
  }

  void _navigateToEmployeeDetails(Map<String, String> employee) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EmployeeDetailsScreen(employee: employee),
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
          child: ListView.builder(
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
                      employee['name']![0].toUpperCase(),
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                  title: Text(employee['name']!),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(employee['designation']!),
                      Text(
                        employee['department']!,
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
                          color: employee['status'] == 'Active' ? Colors.green : Colors.orange,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          employee['status']!,
                          style: const TextStyle(color: Colors.white, fontSize: 12),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'ID: ${employee['id']}',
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

  static final List<Map<String, String>> _mockEmployees = [
    {
      'id': 'EMP001',
      'name': 'John Doe',
      'email': 'john.doe@company.com',
      'phone': '+1-555-0101',
      'designation': 'Senior Developer',
      'department': 'Engineering',
      'status': 'Active',
      'joinDate': '2022-01-15',
      'salary': '\$85,000',
      'manager': 'Alice Johnson',
    },
    {
      'id': 'EMP002',
      'name': 'Sarah Smith',
      'email': 'sarah.smith@company.com',
      'phone': '+1-555-0102',
      'designation': 'HR Manager',
      'department': 'HR',
      'status': 'Active',
      'joinDate': '2021-03-20',
      'salary': '\$75,000',
      'manager': 'Robert Brown',
    },
    {
      'id': 'EMP003',
      'name': 'Mike Johnson',
      'email': 'mike.johnson@company.com',
      'phone': '+1-555-0103',
      'designation': 'Sales Executive',
      'department': 'Sales',
      'status': 'On Leave',
      'joinDate': '2023-06-10',
      'salary': '\$65,000',
      'manager': 'David Wilson',
    },
    {
      'id': 'EMP004',
      'name': 'Emily Brown',
      'email': 'emily.brown@company.com',
      'phone': '+1-555-0104',
      'designation': 'Marketing Specialist',
      'department': 'Marketing',
      'status': 'Active',
      'joinDate': '2022-09-05',
      'salary': '\$70,000',
      'manager': 'Lisa Davis',
    },
    {
      'id': 'EMP005',
      'name': 'David Wilson',
      'email': 'david.wilson@company.com',
      'phone': '+1-555-0105',
      'designation': 'Financial Analyst',
      'department': 'Finance',
      'status': 'Active',
      'joinDate': '2021-11-30',
      'salary': '\$80,000',
      'manager': 'Alice Johnson',
    },
  ];
}
