import 'package:flutter/material.dart';
import 'package:hr360/services/notice_service.dart';
import 'package:hr360/services/employee_service.dart';
import 'package:hr360/models/employee_json_serializable.dart';
import 'package:hr360/widgets/modern_radio_group.dart';
import 'package:hr360/services/auth_service.dart';
import 'package:provider/provider.dart';

class NoticeScreen extends StatefulWidget {
  const NoticeScreen({super.key});

  @override
  State<NoticeScreen> createState() => _NoticeScreenState();
}

class _NoticeScreenState extends State<NoticeScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _messageController = TextEditingController();
  bool _isSending = false;
  
  // Recipient selection options
  RecipientType _recipientType = RecipientType.all;
  List<Employee> _employees = [];
  List<Employee> _managers = [];
  final Map<String, bool> _selectedEmployees = {};

  @override
  void initState() {
    super.initState();
    _loadEmployees();
  }

  Future<void> _loadEmployees() async {
    final employees = await EmployeeService().getEmployees();
    final managers = _getManagers(employees);
    
    setState(() {
      _employees = employees;
      _managers = managers;
      
      // Initialize selection map
      for (var employee in employees) {
        _selectedEmployees[employee.id] = false;
      }
    });
  }

  List<Employee> _getManagers(List<Employee> employees) {
    final managerIds = employees
        .map((e) => e.managerId)
        .where((id) => id != null)
        .cast<String>()
        .toSet();
    return employees.where((e) => managerIds.contains(e.id)).toList();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  List<String> get _effectiveRecipientIds {
    switch (_recipientType) {
      case RecipientType.all:
        return _employees.map((e) => e.id).toList();
      case RecipientType.managers:
        return _managers.map((e) => e.id).toList();
      case RecipientType.individual:
        return _selectedEmployees.entries
            .where((entry) => entry.value)
            .map((entry) => entry.key)
            .toList();
    }
  }

  Future<void> _sendNotice() async {
    if (!_formKey.currentState!.validate()) return;

    final recipientIds = _effectiveRecipientIds;
    if (_recipientType == RecipientType.individual && recipientIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one recipient')),
      );
      return;
    }

    final authService = Provider.of<AuthService>(context, listen: false);
    final user = authService.currentUser;
    if (user == null) {
        ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('User not logged in')),
      );
      return;
    }

    setState(() {
      _isSending = true;
    });

    try {
      bool allSuccessful = true;

      // Notice logic based on recipientType
      if (_recipientType == RecipientType.all) {
        allSuccessful = await NoticeService().sendNotice(
          title: _titleController.text.trim(),
          message: _messageController.text.trim(),
          senderId: user.id,
          organizationId: user.tenantId,
          recipientType: 'all',
          type: 'General',
        );
      } else {
        // Individual notices for each manager/employee selected
        for (String recId in recipientIds) {
          final success = await NoticeService().sendNotice(
            title: _titleController.text.trim(),
            message: _messageController.text.trim(),
            senderId: user.id,
            organizationId: user.tenantId,
            recipientType: 'individual',
            recipientId: recId,
            type: 'General',
          );
          if (!success) allSuccessful = false;
        }
      }

      if (!mounted) return;

      setState(() {
        _isSending = false;
      });

      if (allSuccessful) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Notice sent successfully')),
        );
        _titleController.clear();
        _messageController.clear();
        setState(() {
          _recipientType = RecipientType.all;
          _selectedEmployees.updateAll((key, value) => false);
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to send notice')),
        );
      }
    } catch (e) {
      if (mounted) {
         setState(() => _isSending = false);
         ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error sending notice: $e')),
        );
      }
    }
  }

  void _showEmployeeSelectionDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('Select Recipients'),
              content: SizedBox(
                width: double.maxFinite,
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: _employees.length,
                  itemBuilder: (context, index) {
                    final employee = _employees[index];
                    return CheckboxListTile(
                      title: Text(employee.fullName),
                      subtitle: Text(employee.designation),
                      value: _selectedEmployees[employee.id] ?? false,
                      onChanged: (value) {
                        setState(() {
                          _selectedEmployees[employee.id] = value ?? false;
                        });
                      },
                    );
                  },
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    // Refresh parent UI to show count
                    this.setState(() {}); 
                  },
                  child: const Text('Confirm'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final recipientCount = _effectiveRecipientIds.length;
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Send Notice'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Title',
                  border: OutlineInputBorder(),
                ),
                validator: (value) =>
                    value == null || value.isEmpty ? 'Please enter a title' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _messageController,
                decoration: const InputDecoration(
                  labelText: 'Message',
                  border: OutlineInputBorder(),
                ),
                maxLines: 5,
                validator: (value) =>
                    value == null || value.isEmpty ? 'Please enter a message' : null,
              ),
              const SizedBox(height: 24),
              
              // Recipient Selection Section
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Select Recipients',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      
                      // Recipient Type Selection - Using ModernRadioGroupField
                      ModernRadioGroupField<RecipientType>(
                        values: RecipientType.values,
                        titles: [
                          Text('All Employees (${_employees.length} people)'),
                          Text('Managers Only (${_managers.length} people)'),
                          Text('Select Individual ($recipientCount people)'),
                        ],
                        onChanged: (value) {
                          setState(() {
                            _recipientType = value ?? RecipientType.all;
                          });
                        },
                        initialValue: _recipientType,
                      ),
                      
                      if (_recipientType == RecipientType.individual) ...[
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: _showEmployeeSelectionDialog,
                            icon: const Icon(Icons.people),
                            label: Text(
                              'Choose Employees ($recipientCount selected)',
                              style: const TextStyle(fontSize: 16),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isSending ? null : _sendNotice,
                  child: _isSending
                      ? const CircularProgressIndicator(
                          color: Colors.white,
                        )
                      : Text(
                          'Send Notice to $recipientCount ${recipientCount == 1 ? 'Person' : 'People'}',
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

enum RecipientType {
  all,
  managers,
  individual,
}
