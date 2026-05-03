import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:hr360/models/leave_config.dart';
import 'package:hr360/services/leave_management_service.dart';
import 'package:hr360/services/auth_service.dart';
import 'package:uuid/uuid.dart';

class LeaveSettingsScreen extends StatefulWidget {
  const LeaveSettingsScreen({super.key});

  @override
  State<LeaveSettingsScreen> createState() => _LeaveSettingsScreenState();
}

class _LeaveSettingsScreenState extends State<LeaveSettingsScreen> {
  final LeaveManagementService _service = LeaveManagementService();
  List<LeaveType> _leaveTypes = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadLeaveTypes();
    });
  }

  Future<void> _loadLeaveTypes() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    final authService = Provider.of<AuthService>(context, listen: false);
    final tenantId = authService.currentUser?.tenantId;
    final types = await _service.fetchCorporateLeaveTypes(organizationId: tenantId);
    if (!mounted) return;
    setState(() {
      _leaveTypes = types;
      _isLoading = false;
    });
  }

  void _showEditLeaveTypeDialog(LeaveType type) {
    if (!type.isConfigurable) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This leave type is system-managed and cannot be edited.')),
      );
      return;
    }
    
    final _formKey = GlobalKey<FormState>();
    final _nameController = TextEditingController(text: type.name);
    final _quotaController = TextEditingController(text: type.annualQuota.toString());
    final _conditionController = TextEditingController(text: type.eligibilityCondition ?? '');
    bool _isPaid = type.isPaid;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text('Edit \${type.name}'),
              content: SingleChildScrollView(
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: _nameController,
                        decoration: const InputDecoration(labelText: 'Leave Name'),
                        validator: (v) => v!.isEmpty ? 'Name required' : null,
                      ),
                      TextFormField(
                        controller: _quotaController,
                        decoration: const InputDecoration(labelText: 'Max Days (Quota)'),
                        keyboardType: TextInputType.number,
                        validator: (v) => int.tryParse(v!) == null ? 'Valid number required' : null,
                      ),
                      TextFormField(
                        controller: _conditionController,
                        decoration: const InputDecoration(labelText: 'Eligibility Condition (Optional)'),
                      ),
                      SwitchListTile(
                        title: const Text('Is Paid Leave'),
                        value: _isPaid,
                        onChanged: (val) {
                          setDialogState(() {
                            _isPaid = val;
                          });
                        },
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (_formKey.currentState!.validate()) {
                      final updatedType = LeaveType(
                        id: type.id,
                        name: _nameController.text,
                        description: type.description,
                        annualQuota: int.parse(_quotaController.text),
                        carryForwardLimit: type.carryForwardLimit,
                        isPaid: _isPaid,
                        isConfigurable: type.isConfigurable,
                        requiresApproval: type.requiresApproval,
                        genderApplicability: type.genderApplicability,
                        eligibilityCondition: _conditionController.text.isEmpty ? null : _conditionController.text,
                        createdAt: type.createdAt,
                        updatedAt: DateTime.now(),
                      );
                      Navigator.pop(context);
                      setState(() => _isLoading = true);
                      await _service.updateLeaveType(updatedType);
                      await _loadLeaveTypes();
                    }
                  },
                  child: const Text('Save'),
                ),
              ],
            );
          }
        );
      }
    );
  }

  void _showDeleteConfirmation(LeaveType type) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete ${type.name}'),
        content: Text('Are you sure you want to delete this leave type?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              setState(() => _isLoading = true);
              await _service.deleteLeaveType(type.id);
              await _loadLeaveTypes();
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _showAddLeaveTypeDialog() {
    final authService = Provider.of<AuthService>(context, listen: false);
    final user = authService.currentUser;
    if (user == null) return;
    final tenantId = user.tenantId ?? '';

    final _formKey = GlobalKey<FormState>();
    final _nameController = TextEditingController();
    final _quotaController = TextEditingController();
    final _conditionController = TextEditingController();
    bool _isPaid = true;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Add New Leave Type'),
              content: SingleChildScrollView(
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: _nameController,
                        decoration: const InputDecoration(labelText: 'Leave Name (e.g., Casual Leave)'),
                        validator: (v) => v!.isEmpty ? 'Name required' : null,
                      ),
                      TextFormField(
                        controller: _quotaController,
                        decoration: const InputDecoration(labelText: 'Max Days (Quota)'),
                        keyboardType: TextInputType.number,
                        validator: (v) => int.tryParse(v!) == null ? 'Valid number required' : null,
                      ),
                      TextFormField(
                        controller: _conditionController,
                        decoration: const InputDecoration(labelText: 'Eligibility Condition (Optional)'),
                      ),
                      SwitchListTile(
                        title: const Text('Is Paid Leave'),
                        value: _isPaid,
                        onChanged: (val) {
                          setDialogState(() {
                            _isPaid = val;
                          });
                        },
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (_formKey.currentState!.validate()) {
                      final newId = const Uuid().v4();
                      final newType = LeaveType(
                        id: newId,
                        name: _nameController.text,
                        description: 'Custom leave type',
                        annualQuota: int.parse(_quotaController.text),
                        carryForwardLimit: 0,
                        isPaid: _isPaid,
                        isConfigurable: true,
                        requiresApproval: true,
                        genderApplicability: 'All',
                        eligibilityCondition: _conditionController.text.isEmpty ? null : _conditionController.text,
                        tenantId: tenantId,
                        createdBy: user.id,
                        createdAt: DateTime.now(),
                        updatedAt: DateTime.now(),
                      );
                      Navigator.pop(context);
                      setState(() => _isLoading = true);
                      await _service.addLeaveType(newType);
                      await _loadLeaveTypes();
                    }
                  },
                  child: const Text('Add'),
                ),
              ],
            );
          }
        );
      }
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Leave Policies (Admin)'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddLeaveTypeDialog,
        icon: const Icon(Icons.add),
        label: const Text('Add Leave Type'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              itemCount: _leaveTypes.length,
              itemBuilder: (context, index) {
                final type = _leaveTypes[index];
                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: ListTile(
                    title: Text('${type.name} (${type.id})'),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Max Days: ${type.annualQuota}'),
                        Text(type.isPaid ? 'Paid Leave' : 'Unpaid Leave', style: TextStyle(color: type.isPaid ? Colors.green : Colors.red, fontWeight: FontWeight.bold)),
                        if (type.eligibilityCondition != null && type.eligibilityCondition!.isNotEmpty)
                          Text('Eligibility: ${type.eligibilityCondition}', style: const TextStyle(fontStyle: FontStyle.italic)),
                      ]
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit, color: Colors.blue),
                          onPressed: () => _showEditLeaveTypeDialog(type),
                        ),
                        if (type.isConfigurable)
                          IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () => _showDeleteConfirmation(type),
                          ),
                      ],
                    ),
                    onTap: () => _showEditLeaveTypeDialog(type),
                  ),
                );
              },
            ),
    );
  }
}
