import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/employee_json_serializable.dart';
import '../../models/performance.dart';
import '../../services/employee_service.dart';
import '../../services/performance_service.dart';
import '../../services/auth_service.dart';
import 'hr_review_dialog.dart';

class TeamPerformanceView extends StatefulWidget {
  const TeamPerformanceView({super.key});

  @override
  State<TeamPerformanceView> createState() => _TeamPerformanceViewState();
}

class _TeamPerformanceViewState extends State<TeamPerformanceView> {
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
      final user = Provider.of<AuthService>(context, listen: false).currentUser;
      if (user != null) {
        final emps = await _employeeService.getEmployees(organizationId: user.organizationId);
        if (mounted) {
          setState(() {
            _employees = emps.cast<Employee>();
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error loading team: $e')));
      }
    }
  }

  void _showEmployeeDetails(Employee employee) async {
    // Show a bottom sheet or dialog to view goals and add a review
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _EmployeePerformanceDetails(employee: employee),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    if (_employees.isEmpty) return const Center(child: Text('No employees found in your organization.'));

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _employees.length,
      itemBuilder: (context, index) {
        final emp = _employees[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: Theme.of(context).primaryColor.withValues(alpha: 0.2),
              child: Text(emp.firstName[0], style: TextStyle(color: Theme.of(context).primaryColor)),
            ),
            title: Text('${emp.firstName} ${emp.lastName}'),
            subtitle: Text('${emp.designation} - ${emp.department}'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showEmployeeDetails(emp),
          ),
        );
      },
    );
  }
}

class _EmployeePerformanceDetails extends StatefulWidget {
  final Employee employee;
  const _EmployeePerformanceDetails({required this.employee});

  @override
  State<_EmployeePerformanceDetails> createState() => _EmployeePerformanceDetailsState();
}

class _EmployeePerformanceDetailsState extends State<_EmployeePerformanceDetails> {
  final PerformanceService _performanceService = PerformanceService.instance;
  List<PerformanceGoal> _goals = [];
  List<PerformanceReview> _reviews = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final goals = await _performanceService.fetchGoalsByEmployee(widget.employee.id);
      final reviews = await _performanceService.fetchReviewsByEmployee(widget.employee.id);
      if (mounted) {
        setState(() {
          _goals = goals;
          _reviews = reviews;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.8,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (_, controller) {
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text("${widget.employee.firstName}'s Performance", style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
                ],
              ),
            ),
            if (_isLoading)
               const Expanded(child: Center(child: CircularProgressIndicator()))
            else
              Expanded(
                child: ListView(
                  controller: controller,
                  padding: const EdgeInsets.all(16),
                  children: [
                    const Text('Goals', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    if (_goals.isEmpty) const Text('No goals currently.') 
                    else ..._goals.map((g) => ListTile(
                      title: Text(g.title),
                      subtitle: Text('Progress: ${g.progress}%'),
                      trailing: Icon(g.progress >= 100 ? Icons.check_circle : Icons.pending, 
                        color: g.progress >= 100 ? Colors.green : Colors.orange),
                    )),
                    const Divider(height: 32),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Reviews', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        ElevatedButton.icon(
                          onPressed: () async {
                            final result = await showDialog<bool>(
                              context: context,
                              builder: (context) => HRReviewDialog(employee: widget.employee),
                            );
                            if (result == true) _loadData();
                          },
                          icon: const Icon(Icons.add, size: 16),
                          label: const Text('Add Review'),
                        )
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (_reviews.isEmpty) const Text('No reviews found.')
                    else ..._reviews.map((r) => Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('REVIEW', style: const TextStyle(fontWeight: FontWeight.bold)),
                                Text('Rating: ${r.overallRating}/5.0', style: const TextStyle(color: Colors.blue, fontWeight: FontWeight.bold)),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(r.comments),
                          ],
                        ),
                      ),
                    )),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}
