import 'package:flutter/material.dart';
import 'package:hr360/screens/recruitment/add_employee_screen.dart';
import 'package:hr360/services/employee_service.dart';
import 'package:hr360/models/employee_json_serializable.dart';

class RecruitmentScreen extends StatefulWidget {
  const RecruitmentScreen({super.key});

  @override
  State<RecruitmentScreen> createState() => _RecruitmentScreenState();
}

class _RecruitmentScreenState extends State<RecruitmentScreen> {
  final EmployeeService _employeeService = EmployeeService();
  List<Employee> _employees = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadEmployees();
  }

  Future<void> _loadEmployees() async {
    try {
      final employees = await _employeeService.getEmployees();
      setState(() {
        _employees = employees;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading employees: $e')),
        );
      }
    }
  }

  Future<void> _navigateToAddEmployee() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const AddEmployeeScreen()),
    );

    if (result == true) {
      _loadEmployees();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Recruitment & Employee Management'),
        backgroundColor: Colors.blue,
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _navigateToAddEmployee,
            tooltip: 'Add New Employee',
          ),
        ],
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _employees.isEmpty
                ? Center(
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.people_outline,
                              size: 64, color: Colors.grey),
                          const SizedBox(height: 16),
                          const Text(
                            'No employees found',
                            style: TextStyle(fontSize: 18, color: Colors.grey),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            onPressed: _navigateToAddEmployee,
                            icon: const Icon(Icons.add),
                            label: const Text('Add First Employee'),
                          ),
                          const SizedBox(height: 16),
                          OutlinedButton.icon(
                            onPressed: () {
                              // Navigate to Recruitment Dashboard (where candidates listed)
                              // Assuming route '/recruitment-dashboard' or similar. 
                              // Need to check routes or just push widget.
                              // Let's assume standard named route 'RecruitmentDashboard' or similar exists in main.
                              // Earlier logs showed '/module-selection'.
                              // Let's use MaterialPageRoute to be safe since I know the class name.
                              // Need to import first?
                              // I can't easily import. 
                              // Use Navigator.pushNamed if I can guess the route, or try to add import.
                              // Let's try to find the route name first.
                              Navigator.pushNamed(context, '/ai-recruitment/resume-screening'); // Corrected route
                            }, 
                            icon: const Icon(Icons.search),
                            label: const Text('Recruit Candidates (AI Dashboard)'),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(8),
                    shrinkWrap: true,
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount: _employees.length,
                    itemBuilder: (context, index) {
                      final employee = _employees[index];
                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: Colors.blue,
                            child: Text(
                              '${employee.firstName[0]}${employee.lastName[0]}',
                              style: const TextStyle(color: Colors.white),
                            ),
                          ),
                          title: Text(
                            '${employee.firstName} ${employee.lastName}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: ConstrainedBox(
                            constraints:
                                const BoxConstraints(maxWidth: double.infinity),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(employee.designation),
                                Text(employee.department),
                                Text(
                                    'Joined: ${employee.joiningDate.toString().split(' ')[0]}'),
                              ],
                            ),
                          ),
                          trailing: Text(
                            '\$${employee.salary.toStringAsFixed(0)}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.green,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _navigateToAddEmployee,
        backgroundColor: Colors.blue,
        heroTag: 'recruitment_screen_fab',
        child: const Icon(Icons.add),
      ),
    );
  }
}
