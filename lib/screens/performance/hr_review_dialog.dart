import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../models/employee_json_serializable.dart';
import '../../models/performance.dart';
import '../../services/performance_service.dart';
import '../../services/auth_service.dart';

class HRReviewDialog extends StatefulWidget {
  final Employee employee;

  const HRReviewDialog({required this.employee, super.key});

  @override
  State<HRReviewDialog> createState() => _HRReviewDialogState();
}

class _HRReviewDialogState extends State<HRReviewDialog> {
  final _formKey = GlobalKey<FormState>();
  String _reviewType = 'Annual';
  double _rating = 3.0;
  final TextEditingController _commentsController = TextEditingController();
  final PerformanceService _performanceService = PerformanceService.instance;

  @override
  void dispose() {
    _commentsController.dispose();
    super.dispose();
  }

  Future<void> _submitReview() async {
    if (!_formKey.currentState!.validate()) return;

    final user = Provider.of<AuthService>(context, listen: false).currentUser;
    final reviewerId = user?.id ?? 'HR001';

    final review = PerformanceReview(
      id: const Uuid().v4(),
      employeeId: widget.employee.id,
      reviewerId: reviewerId,
      overallRating: _rating,
      comments: _commentsController.text,
      reviewDate: DateTime.now(),
      status: 'published',
      actionItems: '',
      ratings: {},
    );

    try {
      await _performanceService.addReview(review);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error adding review: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('New Review for \${widget.employee.firstName}'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Review Type'),
              DropdownButtonFormField<String>(
                initialValue: _reviewType,
                items: ['Annual', 'Mid-Year', 'Probation', 'Quarterly']
                    .map((type) => DropdownMenuItem(value: type, child: Text(type)))
                    .toList(),
                onChanged: (val) => setState(() => _reviewType = val ?? 'Annual'),
                decoration: const InputDecoration(border: OutlineInputBorder()),
              ),
              const SizedBox(height: 16),
              const Text('Overall Rating (1.0 - 5.0)'),
              Slider(
                value: _rating,
                min: 1.0,
                max: 5.0,
                divisions: 8,
                label: _rating.toString(),
                onChanged: (val) => setState(() => _rating = val),
              ),
              Center(child: Text(_rating.toStringAsFixed(1), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18))),
              const SizedBox(height: 16),
              TextFormField(
                controller: _commentsController,
                decoration: const InputDecoration(
                  labelText: 'Qualitative Feedback',
                  border: OutlineInputBorder(),
                  hintText: 'Enter detailed feedback...',
                ),
                maxLines: 4,
                validator: (val) => val == null || val.isEmpty ? 'Feedback is required' : null,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
        ElevatedButton(onPressed: _submitReview, child: const Text('Submit Review')),
      ],
    );
  }
}
