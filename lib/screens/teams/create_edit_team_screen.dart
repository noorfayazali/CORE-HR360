import 'package:flutter/material.dart';
import 'package:hr360/models/team.dart';
import 'package:hr360/models/employee_json_serializable.dart';
import 'package:hr360/services/team_service.dart';
import 'package:hr360/services/auth_service.dart';
import 'package:hr360/services/employee_service.dart';

class CreateEditTeamScreen extends StatefulWidget {
  final Team? team;

  const CreateEditTeamScreen({Key? key, this.team}) : super(key: key);

  @override
  _CreateEditTeamScreenState createState() => _CreateEditTeamScreenState();
}

class _CreateEditTeamScreenState extends State<CreateEditTeamScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  
  final TeamService _teamService = TeamService();
  final AuthService _authService = AuthService();

  bool _isLoading = false;
  String _organizationId = '';
  String _managerId = '';

  List<Employee> _availableEmployees = [];
  List<String> _selectedEmployeeIds = [];

  bool get isEditing => widget.team != null;

  @override
  void initState() {
    super.initState();
    if (isEditing) {
      _nameController.text = widget.team!.name;
      _descriptionController.text = widget.team!.description;
    }
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    setState(() => _isLoading = true);
    try {
      final user = _authService.currentUser;
      if (user != null) {
        _managerId = user.id;
        _organizationId = user.tenantId ?? '';

        // Load available employees for this organization
        var orgEmployees = await _teamService.getAvailableEmployeesInOrganization(_organizationId);
        
        // FOR TESTING: Inject a mock employee into the database if none exist
        if (orgEmployees.isEmpty || orgEmployees.length == 1 && orgEmployees.first.id == _managerId) {
          try {
            final mockEmp = Employee(
               id: 'test_emp_001',
               userId: 'test_user_001',
               employeeId: 'EMP-TEST-01',
               firstName: 'Alice',
               lastName: 'Tester',
               email: 'alice.tester@organization.com',
               tenantId: _organizationId,
               dateOfBirth: DateTime(1995, 5, 15),
               gender: 'Female',
               maritalStatus: MaritalStatus.single,
               address: '123 Mock Lane',
               city: 'Mock City',
               state: 'Mock state',
               postalCode: '10001',
               country: 'Mockland',
               department: 'Quality Assurance',
               designation: 'QA Engineer',
               joiningDate: DateTime(2023, 1, 10),
               employmentType: EmploymentType.fullTime,
               salary: 60000.0,
               createdAt: DateTime.now(),
               updatedAt: DateTime.now(),
            );
            await EmployeeService().addEmployee(mockEmp);
            
            // Reload after injecting
            orgEmployees = await _teamService.getAvailableEmployeesInOrganization(_organizationId);
          } catch (e) {
            debugPrint('Failed to inject mock employee: $e');
          }
        }
        
        setState(() {
          // Exclude the manager themselves from the selection list
          _availableEmployees = orgEmployees.where((e) => e.id != _managerId).toList();
        });

        if (isEditing) {
           final members = await _teamService.getTeamMembers(widget.team!.id);
           setState(() {
             _selectedEmployeeIds = members.map((e) => e.id).toList();
           });
        }
      }
    } catch (e) {
      if (mounted) {
         ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to load employees: $e'), backgroundColor: Colors.red),
         );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _saveTeam() async {
     if (!_formKey.currentState!.validate()) return;

     setState(() => _isLoading = true);

     try {
        final now = DateTime.now();
        Team newTeam;
        
        if (isEditing) {
          newTeam = widget.team!.copyWith(
            name: _nameController.text.trim(),
            description: _descriptionController.text.trim(),
            updatedAt: now,
          );
          await _teamService.updateTeam(newTeam, performedByUserId: _managerId);
          
          // Handle member updates
          final currentMembers = await _teamService.getTeamMembers(newTeam.id);
          final currentMemberIds = currentMembers.map((e) => e.id).toSet();
          final newMemberIds = _selectedEmployeeIds.toSet();

          final toAdd = newMemberIds.difference(currentMemberIds);
          final toRemove = currentMemberIds.difference(newMemberIds);

          for (final id in toRemove) {
            await _teamService.removeMemberFromTeam(newTeam.id, id, performedByUserId: _managerId);
          }
          for (final id in toAdd) {
             await _teamService.addMemberToTeam(newTeam.id, id, performedByUserId: _managerId);
          }
          
        } else {
          newTeam = Team(
            id: '', // Will be generated
            name: _nameController.text.trim(),
            description: _descriptionController.text.trim(),
            managerId: _managerId,
            organizationId: _organizationId,
            createdAt: now,
            updatedAt: now,
          );
          final createdTeamId = await _teamService.createTeam(newTeam, performedByUserId: _managerId);
          
          // Add initial members
          for (final empId in _selectedEmployeeIds) {
             await _teamService.addMemberToTeam(createdTeamId, empId, performedByUserId: _managerId);
          }
        }

        if (mounted) {
           ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(isEditing ? 'Team updated successfully' : 'Team created successfully'), backgroundColor: Colors.green),
           );
           Navigator.pop(context, true);
        }
     } catch (e) {
        if (mounted) {
           ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Failed to save team: $e'), backgroundColor: Colors.red),
           );
        }
     } finally {
        if (mounted) setState(() => _isLoading = false);
     }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
       appBar: AppBar(
         title: Text(isEditing ? 'Edit Team' : 'Create Team'),
         actions: [
            if (_isLoading && _availableEmployees.isNotEmpty)
              const Padding(
                padding: EdgeInsets.all(16.0),
                child: SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2)),
              )
            else
              TextButton(
                onPressed: _saveTeam,
                style: TextButton.styleFrom(foregroundColor: Theme.of(context).primaryColor),
                child: const Text('SAVE', style: TextStyle(fontWeight: FontWeight.bold)),
              )
         ],
       ),
       body: _isLoading && _availableEmployees.isEmpty
         ? const Center(child: CircularProgressIndicator())
         : Form(
             key: _formKey,
             child: ListView(
               padding: const EdgeInsets.all(16.0),
               children: [
                 Card(
                   elevation: 2,
                   child: Padding(
                     padding: const EdgeInsets.all(16.0),
                     child: Column(
                       crossAxisAlignment: CrossAxisAlignment.start,
                       children: [
                         const Text('Team Details', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                         const SizedBox(height: 16),
                         TextFormField(
                           controller: _nameController,
                           decoration: const InputDecoration(
                             labelText: 'Team Name',
                             border: OutlineInputBorder(),
                             prefixIcon: Icon(Icons.group),
                           ),
                           validator: (value) => value == null || value.trim().isEmpty ? 'Required' : null,
                         ),
                         const SizedBox(height: 16),
                         TextFormField(
                           controller: _descriptionController,
                           decoration: const InputDecoration(
                             labelText: 'Description',
                             border: OutlineInputBorder(),
                             prefixIcon: Icon(Icons.description),
                           ),
                           maxLines: 3,
                         ),
                       ],
                     ),
                   ),
                 ),
                 const SizedBox(height: 16),
                 const Padding(
                   padding: EdgeInsets.symmetric(horizontal: 8.0),
                   child: Text(
                     'Select Members (Your Organization Only)',
                     style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                   ),
                 ),
                 const SizedBox(height: 8),
                 if (_availableEmployees.isEmpty)
                   const Card(
                     child: Padding(
                       padding: EdgeInsets.all(16.0),
                       child: Text('No other employees found in your organization.'),
                     ),
                   )
                 else
                   Card(
                     elevation: 2,
                     child: ListView.separated(
                       shrinkWrap: true,
                       physics: const NeverScrollableScrollPhysics(),
                       itemCount: _availableEmployees.length,
                       separatorBuilder: (context, index) => const Divider(height: 1),
                       itemBuilder: (context, index) {
                         final employee = _availableEmployees[index];
                         final isSelected = _selectedEmployeeIds.contains(employee.id);
                         
                         return CheckboxListTile(
                           title: Text(employee.fullName, style: const TextStyle(fontWeight: FontWeight.bold)),
                           subtitle: Column(
                             mainAxisSize: MainAxisSize.min,
                             crossAxisAlignment: CrossAxisAlignment.start,
                             children: [
                               Text(employee.designation),
                               Text(employee.email, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                             ],
                           ),
                           secondary: CircleAvatar(
                              backgroundColor: Theme.of(context).primaryColor,
                              child: Text(employee.firstName.isNotEmpty ? employee.firstName[0].toUpperCase() : '?'),
                           ),
                           value: isSelected,
                           onChanged: (bool? value) {
                             setState(() {
                               if (value == true) {
                                 _selectedEmployeeIds.add(employee.id);
                               } else {
                                 _selectedEmployeeIds.remove(employee.id);
                               }
                             });
                           },
                         );
                       },
                     ),
                   )
               ],
             ),
           ),
    );
  }
}
