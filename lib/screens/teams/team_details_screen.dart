import 'package:flutter/material.dart';
import 'package:hr360/models/team.dart';
import 'package:hr360/models/employee_json_serializable.dart';
import 'package:hr360/services/team_service.dart';
import 'package:hr360/services/task_service.dart';
import 'package:hr360/services/auth_service.dart';

class TeamDetailsScreen extends StatefulWidget {
  final Team team;

  const TeamDetailsScreen({Key? key, required this.team}) : super(key: key);

  @override
  _TeamDetailsScreenState createState() => _TeamDetailsScreenState();
}

class _TeamDetailsScreenState extends State<TeamDetailsScreen> {
  final TeamService _teamService = TeamService();
  
  late Team _team;
  List<Employee> _members = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _team = widget.team;
    _loadMembers();
  }

  Future<void> _loadMembers() async {
    setState(() => _isLoading = true);
    try {
      final members = await _teamService.getTeamMembers(_team.id);
      if (mounted) {
        setState(() {
          _members = members;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
         setState(() => _isLoading = false);
         ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error loading members: $e'), backgroundColor: Colors.red),
         );
      }
    }
  }

  Future<void> _deleteTeam() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Team'),
        content: Text('Are you sure you want to delete ${_team.name}? This will remove all members from the team.'),
        actions: [
          TextButton(
             onPressed: () => Navigator.pop(context, false),
             child: const Text('CANCEL'),
          ),
          TextButton(
             onPressed: () => Navigator.pop(context, true),
             child: const Text('DELETE', style: TextStyle(color: Colors.red)),
          ),
        ],
      )
    );

    if (confirm == true) {
      setState(() => _isLoading = true);
      try {
         await _teamService.deleteTeam(_team.id);
         if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
               const SnackBar(content: Text('Team deleted successfully'), backgroundColor: Colors.green),
            );
            Navigator.pop(context, true); // true indicates a refresh is needed
         }
      } catch (e) {
         if (mounted) {
            setState(() => _isLoading = false);
            ScaffoldMessenger.of(context).showSnackBar(
               SnackBar(content: Text('Failed to delete team: $e'), backgroundColor: Colors.red),
            );
         }
      }
    }
  }

  Future<void> _removeMember(Employee employee) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove Member'),
        content: Text('Remove ${employee.fullName} from this team?'),
        actions: [
          TextButton(
             onPressed: () => Navigator.pop(context, false),
             child: const Text('CANCEL'),
          ),
          TextButton(
             onPressed: () => Navigator.pop(context, true),
             child: const Text('REMOVE', style: TextStyle(color: Colors.red)),
          ),
        ],
      )
    );

    if (confirm == true) {
       setState(() => _isLoading = true);
       try {
          await _teamService.removeMemberFromTeam(_team.id, employee.id);
          await _loadMembers(); // Reload list
       } catch (e) {
          if (mounted) {
             setState(() => _isLoading = false);
             ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Error removing member: $e'), backgroundColor: Colors.red),
             );
          }
       }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_team.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: () async {
               final result = await Navigator.pushNamed(
                 context, 
                 '/teams/create',
                 arguments: {'team': _team},
               );
               if (result == true) {
                  _loadMembers(); // Reload just in case members changed
               }
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete),
            onPressed: _deleteTeam,
          )
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _members.isEmpty ? null : _assignTaskToTeam,
        icon: const Icon(Icons.assignment),
        label: const Text('Assign Task'),
      ),
      body: _isLoading 
         ? const Center(child: CircularProgressIndicator())
         : Column(
             crossAxisAlignment: CrossAxisAlignment.start,
             children: [
               Container(
                 width: double.infinity,
                 padding: const EdgeInsets.all(16),
                 child: Card(
                   elevation: 2,
                   child: Padding(
                     padding: const EdgeInsets.all(16.0),
                     child: Column(
                       crossAxisAlignment: CrossAxisAlignment.start,
                       children: [
                         Text('Description', style: TextStyle(fontSize: 14, color: Colors.grey[600])),
                         const SizedBox(height: 8),
                         Text(_team.description.isNotEmpty ? _team.description : 'No description provided.', 
                              style: const TextStyle(fontSize: 16)),
                         const SizedBox(height: 16),
                         Text('Total Members: ${_members.length}', style: const TextStyle(fontWeight: FontWeight.bold)),
                       ],
                     ),
                   ),
                 ),
               ),
               const Padding(
                 padding: EdgeInsets.symmetric(horizontal: 20.0, vertical: 8.0),
                 child: Text('Team Members', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
               ),
               Expanded(
                 child: _members.isEmpty 
                    ? Center(
                        child: Text('No members in this team.', style: TextStyle(color: Colors.grey[600]))
                      )
                    : ListView.builder(
                        itemCount: _members.length,
                        itemBuilder: (context, index) {
                          final member = _members[index];
                          return ListTile(
                             leading: CircleAvatar(
                                child: Text(member.firstName.isNotEmpty ? member.firstName[0].toUpperCase() : '?'),
                             ),
                             title: Text(member.fullName),
                             subtitle: Column(
                               mainAxisSize: MainAxisSize.min,
                               crossAxisAlignment: CrossAxisAlignment.start,
                               children: [
                                 Text(member.designation),
                                 Text(member.email, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                               ],
                             ),
                             trailing: IconButton(
                               icon: const Icon(Icons.remove_circle_outline, color: Colors.red),
                               onPressed: () => _removeMember(member),
                             ),
                          );
                        },
                      ),
               )
             ],
          ),
    );
  }

  Future<void> _assignTaskToTeam() async {
    final titleController = TextEditingController();
    final descController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Assign Task to Team'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: titleController,
                decoration: const InputDecoration(labelText: 'Task Title', border: OutlineInputBorder()),
                validator: (val) => val == null || val.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: descController,
                decoration: const InputDecoration(labelText: 'Description', border: OutlineInputBorder()),
                maxLines: 3,
                validator: (val) => val == null || val.isEmpty ? 'Required' : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('CANCEL'),
          ),
          ElevatedButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                 Navigator.pop(context, true);
              }
            },
            child: const Text('ASSIGN'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      setState(() => _isLoading = true);
      try {
        final taskService = TaskService();
        final authService = AuthService();
        final assignerId = authService.currentUser?.id ?? _team.managerId;

        for (final member in _members) {
           await taskService.createTask(
             assigneeId: member.id,
             assignerId: assignerId,
             title: titleController.text.trim(),
             description: descController.text.trim(),
           );
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
             const SnackBar(content: Text('Task assigned to all team members.'), backgroundColor: Colors.green),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
             SnackBar(content: Text('Failed to assign task: $e'), backgroundColor: Colors.red),
          );
        }
      } finally {
        if (mounted) {
           setState(() => _isLoading = false);
        }
      }
    }
  }
}
