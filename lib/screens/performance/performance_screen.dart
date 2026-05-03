import 'package:flutter/material.dart';
import '../../models/performance.dart';
import '../../services/performance_service.dart';
import '../../services/auth_service.dart';
import 'add_goal_dialog.dart';
import 'update_progress_dialog.dart';
import 'package:provider/provider.dart';
import 'team_performance_view.dart';

class PerformanceScreen extends StatefulWidget {
  const PerformanceScreen({super.key});

  @override
  State<PerformanceScreen> createState() => _PerformanceScreenState();
}

enum GoalFilter { all, inProgress, completed }

class _PerformanceScreenState extends State<PerformanceScreen> {
  final PerformanceService _performanceService = PerformanceService.instance;
  List<PerformanceGoal> _goals = [];
  List<PerformanceGoal> _filteredGoals = [];
  bool _isLoading = true;
  GoalFilter _currentFilter = GoalFilter.all;

  @override
  void initState() {
    super.initState();
    _loadGoals();
  }

  Future<void> _loadGoals() async {
    try {
      // Load goals for the current user
      final userId = AuthService().currentUser?.id ?? 'EMP001';
      await _performanceService.loadGoals(userId);
      final goals = _performanceService.goals;
      if (mounted) {
        setState(() {
          _goals = goals;
          _applyFilter();
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load goals: $e')),
        );
      }
    }
  }

  void _applyFilter() {
    switch (_currentFilter) {
      case GoalFilter.all:
        _filteredGoals = _goals;
        break;
      case GoalFilter.inProgress:
        _filteredGoals = _goals.where((goal) => goal.progress < 100).toList();
        break;
      case GoalFilter.completed:
        _filteredGoals = _goals.where((goal) => goal.progress >= 100).toList();
        break;
    }
  }

  void _changeFilter(GoalFilter filter) {
    setState(() {
      _currentFilter = filter;
      _applyFilter();
    });
  }

  Future<void> _addNewGoal() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => const AddGoalDialog(),
    );

    if (result == true) {
      // Refresh the goals list
      _loadGoals();
    }
  }

  Future<void> _updateGoalProgress(PerformanceGoal goal) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => UpdateProgressDialog(goal: goal),
    );

    if (result == true) {
      // Refresh the goals list
      _loadGoals();
    }
  }

  Future<void> _deleteGoal(PerformanceGoal goal) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Goal'),
        content: Text('Are you sure you want to delete "${goal.title}"? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await _performanceService.deleteGoal(goal.id);
        _loadGoals();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Goal deleted successfully')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to delete goal: $e')),
          );
        }
      }
    }
  }

  void _handleMenuAction(String action, PerformanceGoal goal) {
    switch (action) {
      case 'edit':
        _editGoal(goal);
        break;
      case 'update_progress':
        _updateGoalProgress(goal);
        break;
      case 'delete':
        _deleteGoal(goal);
        break;
    }
  }

  Future<void> _editGoal(PerformanceGoal goal) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AddGoalDialog(goal: goal),
    );

    if (result == true) {
      // Refresh the goals list
      _loadGoals();
    }
  }

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final user = authService.currentUser;
    final isHR = user != null && (user.isHR || user.isAdmin);

    if (isHR) {
      return DefaultTabController(
        length: 2,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Performance'),
            bottom: const TabBar(
              tabs: [
                Tab(text: 'Team Performance'),
                Tab(text: 'My Goals'),
              ],
            ),
          ),
          body: TabBarView(
            children: [
              const TeamPerformanceView(),
              _buildMyGoalsView(),
            ],
          ),
          floatingActionButton: FloatingActionButton(
            onPressed: _addNewGoal,
            tooltip: 'Add Performance Goal',
            child: const Icon(Icons.add),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Performance'),
        actions: [
          PopupMenuButton<GoalFilter>(
            onSelected: _changeFilter,
            itemBuilder: (context) => [
              const PopupMenuItem(value: GoalFilter.all, child: Text('All Goals')),
              const PopupMenuItem(value: GoalFilter.inProgress, child: Text('In Progress')),
              const PopupMenuItem(value: GoalFilter.completed, child: Text('Completed')),
            ],
            icon: const Icon(Icons.filter_list),
          ),
        ],
      ),
      body: _buildMyGoalsView(),
      floatingActionButton: FloatingActionButton(
        onPressed: _addNewGoal,
        tooltip: 'Add Performance Goal',
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildMyGoalsView() {
    return _isLoading
        ? const Center(child: CircularProgressIndicator())
        : _goals.isEmpty
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('No performance goals found'),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: _addNewGoal,
                      icon: const Icon(Icons.add),
                      label: const Text('Add Your First Goal'),
                    ),
                  ],
                ),
              )
            : ListView.builder(
                itemCount: _filteredGoals.length,
                itemBuilder: (context, index) {
                  final goal = _filteredGoals[index];
                  return _buildPerformanceCard(
                    context,
                    goal.title,
                    goal.description,
                    goal.progress,
                    _getColorForProgress(goal.progress),
                    goal,
                  );
                },
              );
  }


  Color _getColorForProgress(double progress) {
    if (progress >= 80) return Colors.green;
    if (progress >= 60) return Colors.blue;
    if (progress >= 40) return Colors.orange;
    return Colors.red;
  }

  Widget _buildPerformanceCard(BuildContext context, String title, String description, double progress, Color color, PerformanceGoal goal) {
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (value) => _handleMenuAction(value, goal),
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'edit',
                      child: Text('Edit Goal'),
                    ),
                    const PopupMenuItem(
                      value: 'update_progress',
                      child: Text('Update Progress'),
                    ),
                    const PopupMenuItem(
                      value: 'delete',
                      child: Text('Delete Goal'),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(description),
            const SizedBox(height: 16),
            LinearProgressIndicator(
              value: progress / 100,
              backgroundColor: color.withValues(alpha: 0.2),
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${progress.toStringAsFixed(0)}% Complete',
                  style: TextStyle(color: color),
                ),
                TextButton.icon(
                  onPressed: () => _updateGoalProgress(goal),
                  icon: const Icon(Icons.edit, size: 16),
                  label: const Text('Update'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
