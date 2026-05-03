import 'package:flutter/material.dart';
import '../../models/performance.dart';
import '../../services/performance_service.dart';

class UpdateProgressDialog extends StatefulWidget {
  final PerformanceGoal goal;

  const UpdateProgressDialog({super.key, required this.goal});

  @override
  State<UpdateProgressDialog> createState() => _UpdateProgressDialogState();
}

class _UpdateProgressDialogState extends State<UpdateProgressDialog> {
  late double _currentValue;
  final TextEditingController _valueController = TextEditingController();
  bool _isLoading = false;

  final PerformanceService _performanceService = PerformanceService.instance;

  @override
  void initState() {
    super.initState();
    _currentValue = widget.goal.current;
    _valueController.text = _currentValue.toString();
  }

  @override
  void dispose() {
    _valueController.dispose();
    super.dispose();
  }

  Future<void> _updateProgress() async {
    final newValue = double.tryParse(_valueController.text);
    if (newValue == null || newValue < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid positive number')),
      );
      return;
    }

    if (newValue > widget.goal.target) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Progress cannot exceed target value')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      await _performanceService.updateGoalProgress(widget.goal.id, newValue);

      if (mounted) {
        Navigator.of(context).pop(true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Progress updated successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update progress: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final progressPercentage = (_currentValue / widget.goal.target) * 100;

    return AlertDialog(
      title: const Text('Update Goal Progress'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              widget.goal.title,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            Text('Target: ${widget.goal.target} ${widget.goal.unit}'),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: progressPercentage / 100,
              backgroundColor: Colors.grey[300],
              valueColor: AlwaysStoppedAnimation<Color>(
                progressPercentage >= 100 ? Colors.green : Colors.blue,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${progressPercentage.toStringAsFixed(1)}% Complete',
              style: TextStyle(
                color: progressPercentage >= 100 ? Colors.green : Colors.blue,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _valueController,
              decoration: InputDecoration(
                labelText: 'Current Progress (${widget.goal.unit})',
                hintText: 'Enter current value',
                border: const OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
              onChanged: (value) {
                final newValue = double.tryParse(value) ?? 0;
                setState(() {
                  _currentValue = newValue;
                });
              },
            ),
            const SizedBox(height: 8),
            Text(
              'Range: 0 - ${widget.goal.target} ${widget.goal.unit}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isLoading ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _isLoading ? null : _updateProgress,
          child: _isLoading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Update Progress'),
        ),
      ],
    );
  }
}
