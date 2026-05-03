import 'package:flutter/material.dart';
import '../../models/performance.dart';
import '../../services/performance_service.dart';
import '../../services/auth_service.dart';
import 'add_goal_dialog.dart';
import 'update_progress_dialog.dart';

class PerformanceDashboardView extends StatefulWidget {
  const PerformanceDashboardView({super.key});

  @override
  State<PerformanceDashboardView> createState() => _PerformanceDashboardViewState();
}

class _PerformanceDashboardViewState extends State<PerformanceDashboardView> {
  final PerformanceService _performanceService = PerformanceService.instance;
  List<PerformanceGoal> _goals = [];
  bool _isLoading = true;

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
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _addNewGoal() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => const AddGoalDialog(),
    );
    if (result == true) _loadGoals();
  }

  Future<void> _updateGoalProgress(PerformanceGoal goal) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => UpdateProgressDialog(goal: goal),
    );
    if (result == true) _loadGoals();
  }

    Future<void> _editGoal(PerformanceGoal goal) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AddGoalDialog(goal: goal),
    );
    if (result == true) _loadGoals();
  }

  Future<void> _deleteGoal(PerformanceGoal goal) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Goal'),
        content: Text('Delete "${goal.title}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _performanceService.deleteGoal(goal.id);
      _loadGoals();
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Performance Goals',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                IconButton(
                  onPressed: _addNewGoal,
                  icon: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.add, color: Theme.of(context).primaryColor),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            if (_isLoading)
              const Center(child: CircularProgressIndicator())
            else if (_goals.isEmpty)
              _buildEmptyState()
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _goals.length,
                itemBuilder: (context, index) {
                  final goal = _goals[index];
                  return _buildGoalCard(goal);
                },
              ),
              
            const SizedBox(height: 80), // Bottom padding
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(32),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          Icon(Icons.track_changes, size: 48, color: Colors.grey.shade400),
          const SizedBox(height: 16),
          Text(
            'No goals set yet',
            style: TextStyle(color: Colors.grey.shade600, fontSize: 16),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _addNewGoal,
            child: const Text('Add Your First Goal'),
          ),
        ],
      ),
    );
  }

  Widget _buildGoalCard(PerformanceGoal goal) {
    final color = _getColorForProgress(goal.progress);
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        goal.title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Due: ${goal.deadline.toString().split(' ')[0]}',
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (val) {
                    if (val == 'edit') _editGoal(goal);
                    if (val == 'update') _updateGoalProgress(goal);
                    if (val == 'delete') _deleteGoal(goal);
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(value: 'edit', child: Text('Edit')),
                    const PopupMenuItem(value: 'update', child: Text('Update Progress')),
                    const PopupMenuItem(value: 'delete', child: Text('Delete', style: TextStyle(color: Colors.red))),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: goal.progress / 100,
              backgroundColor: color.withValues(alpha: 0.1),
              valueColor: AlwaysStoppedAnimation(color),
              minHeight: 8,
              borderRadius: BorderRadius.circular(4),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${goal.progress.toInt()}%',
                  style: TextStyle(color: color, fontWeight: FontWeight.bold),
                ),
                Text(
                  goal.status.toUpperCase(),
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color _getColorForProgress(double progress) {
    if (progress >= 80) return Colors.green;
    if (progress >= 60) return Colors.blue;
    if (progress >= 40) return Colors.orange;
    return Colors.red;
  }
}
