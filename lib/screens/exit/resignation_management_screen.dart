
import 'package:flutter/material.dart';
import 'package:hr360/models/exit_management.dart';
import 'package:hr360/services/exit_service.dart';
import 'package:intl/intl.dart';

class ResignationManagementScreen extends StatefulWidget {
  const ResignationManagementScreen({super.key});

  @override
  State<ResignationManagementScreen> createState() => _ResignationManagementScreenState();
}

class _ResignationManagementScreenState extends State<ResignationManagementScreen> {
  final ExitService _service = ExitService();
  List<Resignation> _resignations = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final list = await _service.getAllResignations();
    if (mounted) {
      setState(() {
        _resignations = list;
        _isLoading = false;
      });
    }
  }

  Future<void> _updateStatus(String id, ResignationStatus status, String comment) async {
    await _service.updateResignationStatus(id, status, comments: comment);
    _loadData();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Exit Management')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _resignations.isEmpty 
              ? _buildEmptyState()
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _resignations.length,
                  itemBuilder: (context, index) {
                    final item = _resignations[index];
                    return Card(
                      color: item.status == ResignationStatus.pending 
                          ? Colors.orange.withValues(alpha: 0.1) 
                          : Colors.white,
                      child: ExpansionTile(
                        title: Text('Resignation: ${item.employeeId}'),
                        subtitle: Text('Status: ${item.status.name.toUpperCase()}'),
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Reason: ${item.reason}'),
                                Text('Submitted: ${DateFormat('yyyy-MM-dd').format(item.submissionDate)}'),
                                Text('Proposed Last Day: ${DateFormat('yyyy-MM-dd').format(item.proposedLastWorkingDay)}'),
                                if (item.managerComments != null)
                                  Text('Manager Comments: ${item.managerComments}', style: const TextStyle(fontWeight: FontWeight.bold)),
                                const SizedBox(height: 10),
                                if (item.status == ResignationStatus.pending)
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      TextButton(
                                        onPressed: () => _updateStatus(item.id, ResignationStatus.rejected, 'Retained after discussion'),
                                        child: const Text('Reject (Retain)'),
                                      ),
                                      ElevatedButton(
                                        onPressed: () => _updateStatus(item.id, ResignationStatus.approved, 'Process FnF'),
                                        child: const Text('Approve & Start FnF'),
                                      ),
                                    ],
                                  )
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.check_circle_outline, size: 80, color: Colors.green.shade400),
          const SizedBox(height: 16),
          Text(
            'No Active Resignations',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.grey.shade800),
          ),
          const SizedBox(height: 8),
          Text(
            'All exit management queues are clear.',
            style: TextStyle(color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }
}
