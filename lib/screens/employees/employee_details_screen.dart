import 'package:flutter/material.dart';
import 'package:hr360/screens/employees/tasks_list_widget.dart';

class EmployeeDetailsScreen extends StatelessWidget {
  final Map<String, String> employee;

  const EmployeeDetailsScreen({super.key, required this.employee});

  @override
  Widget build(BuildContext context) {
    final firstName = employee['firstName'] ?? '';
    final lastName = employee['lastName'] ?? '';
    final name = (firstName.isEmpty && lastName.isEmpty) ? 'Unknown Employee' : '$firstName $lastName'.trim();
    final initials = (firstName.isNotEmpty ? firstName[0] : '') + (lastName.isNotEmpty ? lastName[0] : '');
    final avatarLetter = initials.isNotEmpty ? initials : '?';
    
    final designation = employee['designation']?.isNotEmpty == true ? employee['designation']! : 'No Designation';
    final status = employee['status']?.isNotEmpty == true ? employee['status']! : 'Active';
    final email = employee['email']?.isNotEmpty == true ? employee['email']! : 'N/A';
    final phone = employee['phoneNumber']?.isNotEmpty == true ? employee['phoneNumber']! : 'N/A';
    final empId = employee['id'] ?? employee['employeeId'] ?? 'N/A';
    final department = employee['department']?.isNotEmpty == true ? employee['department']! : 'N/A';
    final joiningDate = employee['joiningDate']?.isNotEmpty == true ? employee['joiningDate']! : 'N/A';
    final salary = employee['salary']?.isNotEmpty == true ? employee['salary']! : 'N/A';
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Employee Details'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: () {
              // Navigate to edit employee screen
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Profile Section
            Center(
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 50,
                    backgroundColor: Theme.of(context).primaryColor,
                    child: Text(
                      avatarLetter.toUpperCase(),
                      style: const TextStyle(fontSize: 32, color: Colors.white),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    name,
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    designation,
                    style: const TextStyle(fontSize: 18, color: Colors.grey),
                  ),
                  const SizedBox(height: 8),
                  Chip(
                    label: Text(
                      status,
                      style: const TextStyle(color: Colors.white),
                    ),
                    backgroundColor: status == 'Active' 
                        ? Colors.green 
                        : Colors.orange,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 30),
            
            // Contact Information
            _buildSection('Contact Information', [
              _buildDetailRow('Email', email),
              _buildDetailRow('Phone', phone),
            ]),
            
            // Employment Details
            _buildSection('Employment Details', [
              _buildDetailRow('Employee ID', empId),
              _buildDetailRow('Department', department),
              _buildDetailRow('Designation', designation),
              _buildDetailRow('Joining Date', joiningDate),
              _buildDetailRow('Salary', salary == 'N/A' ? salary : '\$$salary'),
            ]),
            
            // Additional Information
            _buildSection('Additional Information', [
              _buildDetailRow('Status', status),
            ]),
            
            const SizedBox(height: 30),
            
            // Tasks Section
            TasksListWidget(
              employeeId: empId,
              employeeName: name,
            ),
            
            const SizedBox(height: 30),
            
            // Action Buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ElevatedButton.icon(
                  icon: const Icon(Icons.edit),
                  label: const Text('Edit'),
                  onPressed: () {
                    // Navigate to edit screen
                  },
                ),
                ElevatedButton.icon(
                  icon: const Icon(Icons.email),
                  label: const Text('Contact'),
                  onPressed: () {
                    // Open email
                  },
                ),
                ElevatedButton.icon(
                  icon: const Icon(Icons.phone),
                  label: const Text('Call'),
                  onPressed: () {
                    // Make phone call
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        ...children,
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }
}
