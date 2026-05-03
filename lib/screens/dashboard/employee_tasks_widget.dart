import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:hr360/services/auth_service.dart';
import 'package:hr360/services/task_service.dart';

class EmployeeTasksWidget extends StatefulWidget {
  const EmployeeTasksWidget({super.key});

  @override
  State<EmployeeTasksWidget> createState() => _EmployeeTasksWidgetState();
}

class _EmployeeTasksWidgetState extends State<EmployeeTasksWidget> {
  final TaskService _taskService = TaskService();

  void _updateTaskProgress(TaskItem task, double newProgress) async {
    String status = 'In Progress';
    if (newProgress == 0) status = 'Pending';
    if (newProgress == 100) status = 'Completed';

    try {
      await _taskService.updateTaskProgress(task.id, newProgress, status);
      setState(() {}); // Refresh UI
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update task: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context, listen: false);
    final currentUser = authService.currentUser;

    if (currentUser == null) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'My Tasks',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: () => setState(() {}),
            ),
          ],
        ),
        const SizedBox(height: 12),
        FutureBuilder<List<TaskItem>>(
          future: _taskService.getTasksForEmployee(currentUser.id),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Text('Error loading tasks: \${snapshot.error}');
            }

            final tasks = snapshot.data ?? [];

            if (tasks.isEmpty) {
              return Card(
                elevation: 0,
                color: Colors.grey.shade50,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: Colors.grey.shade200),
                ),
                child: const Padding(
                  padding: EdgeInsets.all(24.0),
                  child: Center(
                    child: Text(
                      'You have no assigned tasks.',
                      style: TextStyle(color: Colors.grey),
                    ),
                  ),
                ),
              );
            }

            return ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: tasks.length,
              itemBuilder: (context, index) {
                final task = tasks[index];
                final progressColor = task.progress == 100 
                    ? Colors.green 
                    : (task.progress > 0 ? Colors.blue : Colors.grey);

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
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
                                task.title,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: progressColor.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                task.status,
                                style: TextStyle(
                                  color: progressColor,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (task.description.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            task.description,
                            style: TextStyle(color: Colors.grey.shade700),
                          ),
                        ],
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Text(
                              'Progress: \${task.progress.toInt()}%',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: progressColor,
                              ),
                            ),
                          ],
                        ),
                        SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            activeTrackColor: progressColor,
                            inactiveTrackColor: Colors.grey.shade200,
                            thumbColor: progressColor,
                            overlayColor: progressColor.withValues(alpha: 0.2),
                            trackHeight: 8.0,
                          ),
                          child: Slider(
                            value: task.progress,
                            min: 0,
                            max: 100,
                            divisions: 10, // increments of 10%
                            label: '\${task.progress.toInt()}%',
                            onChanged: (newValue) {
                              // We only update locally to not spam the DB on slide
                              // But wait, Slider is stateless here if we don't hold state.
                              // So we should just use onChangeEnd or rebuild.
                              // For simplicity, we can rebuild immediately but that might be janky.
                              // Let's use onChangeEnd
                            },
                            onChangeEnd: (newValue) {
                              _updateTaskProgress(task, newValue);
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }
}
