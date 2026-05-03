import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:hr360/models/exit_management.dart';
import 'package:hr360/services/exit_service.dart';
import 'package:hr360/services/auth_service.dart';
import 'package:intl/intl.dart';

class ResignationScreen extends StatefulWidget {
  const ResignationScreen({super.key});

  @override
  State<ResignationScreen> createState() => _ResignationScreenState();
}

class _ResignationScreenState extends State<ResignationScreen> {
  final _reasonController = TextEditingController();
  DateTime? _lastWorkingDay;
  final ExitService _exitService = ExitService();
  bool _isLoading = false;
  Resignation? _existingResignation;

  @override
  void initState() {
    super.initState();
    _checkExistingResignation();
  }

  Future<void> _checkExistingResignation() async {
    final user = Provider.of<AuthService>(context, listen: false).currentUser;
    if (user != null) {
      final res = await _exitService.getResignation(user.id);
      if (mounted) {
        setState(() {
          _existingResignation = res;
        });
      }
    }
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 30)),
      firstDate: DateTime.now().add(const Duration(days: 14)), // Min notice period
      lastDate: DateTime.now().add(const Duration(days: 90)),
    );
    if (picked != null && picked != _lastWorkingDay) {
      setState(() {
        _lastWorkingDay = picked;
      });
    }
  }

  Future<void> _submitResignation() async {
    if (_reasonController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please provide a reason')));
      return;
    }
    
    if (_lastWorkingDay == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select a proposed last working day')));
      return;
    }

    setState(() => _isLoading = true);
    
    try {
      final user = Provider.of<AuthService>(context, listen: false).currentUser;
      if (user == null) throw Exception('Not logged in');

      final resignation = Resignation(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        employeeId: user.id,
        reason: _reasonController.text.trim(),
        submissionDate: DateTime.now(),
        proposedLastWorkingDay: _lastWorkingDay!,
        status: ResignationStatus.pending,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      await _exitService.submitResignation(resignation);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Resignation submitted successfully')));
        _checkExistingResignation();
      }
    } catch (e) {
      if (mounted) {
         ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Resignation')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: _existingResignation != null 
            ? _buildStatusView() 
            : _buildSubmissionForm(),
      ),
    );
  }

  Widget _buildStatusView() {
    final res = _existingResignation!;
    Color statusColor = Colors.orange;
    if (res.status == ResignationStatus.approved) statusColor = Colors.green;
    if (res.status == ResignationStatus.rejected) statusColor = Colors.red;

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            Icon(
              res.status == ResignationStatus.approved ? Icons.check_circle : 
              res.status == ResignationStatus.rejected ? Icons.cancel : Icons.hourglass_full,
              size: 64, color: statusColor,
            ),
            const SizedBox(height: 16),
            Text('Resignation ${res.status.name.toUpperCase()}', 
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: statusColor)),
            const Divider(height: 32),
            _buildDetailRow('Submitted On', DateFormat('yMMMd').format(res.submissionDate)),
            _buildDetailRow('Proposed Last Day', DateFormat('yMMMd').format(res.proposedLastWorkingDay)),
            if (res.approvedLastWorkingDay != null)
              _buildDetailRow('Approved Last Day', DateFormat('yMMMd').format(res.approvedLastWorkingDay!)),
            _buildDetailRow('Reason', res.reason),
            if (res.managerComments != null)
              _buildDetailRow('HR Comments', res.managerComments!),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 2, child: Text(label, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.grey))),
          Expanded(flex: 3, child: Text(value)),
        ],
      ),
    );
  }

  Widget _buildSubmissionForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Submit Resignation', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        const Text('Please provide your reason for leaving and your proposed last working day. The standard notice period is 30 days.'),
        const SizedBox(height: 24),
        TextField(
          controller: _reasonController,
          maxLines: 4,
          decoration: InputDecoration(
            labelText: 'Reason for Resignation',
            hintText: 'E.g., Career growth, higher education, personal reasons...',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            alignLabelWithHint: true,
          ),
        ),
        const SizedBox(height: 16),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Proposed Last Working Day'),
          subtitle: Text(_lastWorkingDay == null ? 'Not selected' : DateFormat('yMMMd').format(_lastWorkingDay!)),
          trailing: const Icon(Icons.calendar_today),
          onTap: () => _selectDate(context),
        ),
        const SizedBox(height: 32),
        ElevatedButton(
          onPressed: _isLoading ? null : _submitResignation,
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: _isLoading 
            ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
            : const Text('Submit Resignation', style: TextStyle(fontSize: 16)),
        ),
      ],
    );
  }
}
