import 'package:flutter/material.dart';
import 'package:hr360/models/team.dart';
import 'package:hr360/services/team_service.dart';
import 'package:hr360/services/auth_service.dart';

class TeamsListScreen extends StatefulWidget {
  const TeamsListScreen({Key? key}) : super(key: key);

  @override
  _TeamsListScreenState createState() => _TeamsListScreenState();
}

class _TeamsListScreenState extends State<TeamsListScreen> {
  final TeamService _teamService = TeamService();
  final AuthService _authService = AuthService();

  List<Team> _teams = [];
  bool _isLoading = true;
  String _organizationId = '';
  String _managerId = '';

  @override
  void initState() {
    super.initState();
    _loadTeams();
  }

  Future<void> _loadTeams() async {
    setState(() => _isLoading = true);
    try {
      final user = _authService.currentUser;
      if (user != null) {
        _managerId = user.id;
        _organizationId = user.tenantId ?? '';

        final teams = await _teamService.getTeamsByManager(_managerId, _organizationId);
        if (mounted) {
          setState(() {
            _teams = teams;
            _isLoading = false;
          });
        }
      } else {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
           SnackBar(content: Text('Error loading teams: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Teams'),
        actions: [
           IconButton(
             icon: const Icon(Icons.refresh),
             onPressed: _loadTeams,
           )
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final result = await Navigator.pushNamed(context, '/teams/create');
          if (result == true) {
            _loadTeams();
          }
        },
        child: const Icon(Icons.add),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _teams.isEmpty
              ? _buildEmptyState()
              : _buildTeamsList(),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.group_off, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'No teams found',
            style: TextStyle(fontSize: 18, color: Colors.grey[600]),
          ),
          const SizedBox(height: 8),
          Text(
            'Create a new team to manage your employees.',
            style: TextStyle(color: Colors.grey[500]),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
             onPressed: () async {
                final result = await Navigator.pushNamed(context, '/teams/create');
                if (result == true) {
                  _loadTeams();
                }
             },
             icon: const Icon(Icons.add),
             label: const Text('Create Team'),
          ),
        ],
      ),
    );
  }

  Widget _buildTeamsList() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _teams.length,
      itemBuilder: (context, index) {
        final team = _teams[index];
        return Card(
          elevation: 2,
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: Theme.of(context).primaryColor.withValues(alpha: 0.1),
              child: const Icon(Icons.group),
            ),
            title: Text(team.name, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text(team.description),
            trailing: const Icon(Icons.chevron_right),
            onTap: () async {
              final result = await Navigator.pushNamed(
                context, 
                '/teams/details',
                arguments: {'team': team},
              );
              if (result == true) {
                 _loadTeams();
              }
            },
          ),
        );
      },
    );
  }
}
