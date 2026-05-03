import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';
import 'package:hr360/services/enhanced_leaves_service.dart';
import 'package:hr360/services/auth_service.dart';
import 'package:hr360/models/user.dart';
import 'package:hr360/models/leave.dart'; // Import Leave model
import 'package:hr360/services/leave_management_service.dart';
import 'package:hr360/models/leave_config.dart';

class LeavesScreen extends StatefulWidget {
  const LeavesScreen({super.key});

  @override
  State<LeavesScreen> createState() => _LeavesScreenState();
}

class _LeavesScreenState extends State<LeavesScreen> {
  final EnhancedLeavesService _enhancedLeavesService = EnhancedLeavesService();
  final LeaveManagementService _leaveManagementService = LeaveManagementService();
  List<LeaveType> _corporateLeaveTypes = [];
  List<Leave> _leaveRequests = []; // Changed to List<Leave>
  Map<String, dynamic>? _leaveBalance;
  List<Leave> _pendingApprovals = []; // Changed to List<Leave>
  List<Map<String, dynamic>> _hrUsers = [];
  bool _isLoading = true;
  CalendarFormat _calendarFormat = CalendarFormat.month;
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  final Map<DateTime, List<Leave>> _leaveEvents = {}; // Changed to List<Leave>

  bool _canApprove = false;

  @override
  void initState() {
    super.initState();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadData();
  }

  Future<void> _loadData() async {
    final authService = Provider.of<AuthService>(context, listen: false);
    final user = authService.currentUser;
    if (user == null) {
      if (mounted) setState(() => _isLoading = false);
      return;
    }

    // Determine if user can approve leaves
    final canApprove =
        user.role == UserRole.admin || user.role == UserRole.hr;

    setState(() {
      _isLoading = true;
      _canApprove = canApprove;
    });

    try {
      debugPrint('DEBUG: Calling fetchCorporateLeaveTypes');
      final leaveTypes = await _leaveManagementService.fetchCorporateLeaveTypes(organizationId: user.tenantId);
      debugPrint('DEBUG: Calling getLeaveRequestsByEmployee');
      final leaveRequests =
          await _enhancedLeavesService.getLeaveRequestsByEmployee(user.id);
      debugPrint('DEBUG: Calling getLeaveBalance');
      final leaveBalance =
          await _enhancedLeavesService.getLeaveBalance(user.id);
      
      debugPrint('DEBUG: Checking canApprove logic');
      List<Leave> pendingApprovals = [];
      if (canApprove) {
        if (user.role == UserRole.admin || user.role == UserRole.hr) {
             pendingApprovals = await _enhancedLeavesService.getAllPendingApprovals();
        } else {
             pendingApprovals = await _enhancedLeavesService.getPendingApprovals(user.id);
        }
      }
      
      debugPrint('DEBUG: Calling getHRUsers');
      final hrUsersList = await _enhancedLeavesService.getHRUsers(user.tenantId ?? '');

      debugPrint('DEBUG: Updating state');
      if (mounted) {
        setState(() {
          _corporateLeaveTypes = leaveTypes;
          _leaveRequests = leaveRequests;
          _leaveBalance = leaveBalance;
          _pendingApprovals = pendingApprovals;
          _hrUsers = hrUsersList;
          _isLoading = false;
        });
      }

      _loadLeaveEvents();
    } catch (e, st) {
      if (mounted) {
        debugPrint('DEBUG: Exception caught in _loadData: $e\n$st');
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e | $st'), duration: const Duration(seconds: 10)),
        );
      }
    }
  }

  void _loadLeaveEvents() {
    _leaveEvents.clear();
    for (var request in _leaveRequests) {
      final startDate = request.startDate;
      final endDate = request.endDate;

      for (var date = startDate;
          date.isBefore(endDate.add(const Duration(days: 1)));
          date = date.add(const Duration(days: 1))) {
        final normalizedDate = DateTime(date.year, date.month, date.day);
        if (_leaveEvents[normalizedDate] == null) {
          _leaveEvents[normalizedDate] = [];
        }
        _leaveEvents[normalizedDate]!.add(request);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return DefaultTabController(
      length: _canApprove ? 4 : 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Leave Management'),
          bottom: TabBar(
            isScrollable: true,
            tabs: [
              const Tab(text: 'Balance', icon: Icon(Icons.account_balance_wallet)),
              const Tab(text: 'Calendar', icon: Icon(Icons.calendar_today)),
              const Tab(text: 'Requests', icon: Icon(Icons.list_alt)),
              if (_canApprove)
                const Tab(text: 'Approvals', icon: Icon(Icons.approval)),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildBalanceTab(),
            _buildCalendarTab(),
            _buildRequestsTab(),
            if (_canApprove) _buildApprovalsTab(),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _showLeaveRequestDialog,
          heroTag: 'leaves_screen_fab',
          icon: const Icon(Icons.add),
          label: const Text('Apply Leave'),
        ),
      ),
    );
  }

  Widget _buildBalanceTab() {
    if (_leaveBalance == null) {
      return const Center(child: Text('No leave balance data available'));
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader('Your Balances'),
          const SizedBox(height: 16),
          _buildBalanceGrid(),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _showLeaveRequestDialog,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                backgroundColor: Theme.of(context).primaryColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 4,
              ),
              icon: const Icon(Icons.add_circle_outline, size: 24),
              label: const Text(
                'Apply New Leave Request',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          const SizedBox(height: 80),
        ],
      ),
    );
  }
  
  Widget _buildSectionHeader(String title) {
    return Text(
      title,
      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
    );
  }

   Widget _buildBalanceGrid() {
     final colors = [Colors.blue, Colors.orange, Colors.purple, Colors.pink, Colors.teal, Colors.red, Colors.indigo, Colors.brown, Colors.cyan, Colors.deepOrange, Colors.deepPurple, Colors.grey, Colors.amber, Colors.lime, Colors.indigoAccent];
     
     return Column(
       children: _corporateLeaveTypes.asMap().entries.map((entry) {
         final index = entry.key;
         final leaveType = entry.value;
         final String typeId = leaveType.id;
         
         final String balanceKey = '${typeId}_balance';
         final String usedKey = '${typeId}_used';
         final String allocatedKey = '${typeId}_allocated';
         
         double total = leaveType.annualQuota.toDouble();
         if (_leaveBalance!.containsKey(allocatedKey)) {
             total = (_leaveBalance![allocatedKey] as num).toDouble();
         } else if (_leaveBalance!.containsKey(balanceKey)) {
             double bal = (_leaveBalance![balanceKey] as num).toDouble();
             double us = (_leaveBalance![usedKey] as num?)?.toDouble() ?? 0.0;
             total = bal + us;
         }
         
         double used = 0;
         if (_leaveBalance!.containsKey(usedKey)) {
             used = (_leaveBalance![usedKey] as num).toDouble();
         }
         
         if (!(_leaveBalance!.containsKey(allocatedKey) || _leaveBalance!.containsKey(balanceKey))) {
            String legacyKey = typeId.toLowerCase();
            if (legacyKey == 'el') legacyKey = 'paid';
            if (legacyKey == 'cl') legacyKey = 'casual';
            if (legacyKey == 'sl') legacyKey = 'sick';
            if (legacyKey == 'ml') legacyKey = 'maternity';
            if (legacyKey == 'pl') legacyKey = 'paternity';
            final String legacyBalanceKey = '${legacyKey}Leave';
            final String legacyUsedKey = 'used${legacyKey[0].toUpperCase()}${legacyKey.substring(1)}Leave';
            
            if (_leaveBalance!.containsKey(legacyBalanceKey)) {
              total = (_leaveBalance![legacyBalanceKey] as num).toDouble();
            }
            if (_leaveBalance!.containsKey(legacyUsedKey)) {
              used = (_leaveBalance![legacyUsedKey] as num).toDouble();
            }
         }

         return _buildBalanceCard(leaveType.name, total, used, colors[index % colors.length]);
       }).toList(),
     );
  }


  Widget _buildBalanceCard(String type, double total, double used, Color color) {
    final remaining = total - used;
    final percentage = total > 0 ? (remaining / total) : 0.0;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color.withValues(alpha: 0.8), color],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(type,
                    style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white)),
                Text('${remaining.toStringAsFixed(1)} days left',
                    style: const TextStyle(
                        fontSize: 14,
                        color: Colors.white,
                        fontWeight: FontWeight.w500)),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: percentage,
                backgroundColor: Colors.black.withValues(alpha: 0.1),
                valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                minHeight: 8,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text('Total: ${total.toStringAsFixed(1)}',
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 12)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCalendarTab() {
    return SingleChildScrollView(
      child: Column(
        children: [
           Card(
             margin: const EdgeInsets.all(16),
             elevation: 4,
             shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
             child: TableCalendar(
              firstDay: DateTime.utc(2020, 1, 1),
              lastDay: DateTime.utc(2030, 12, 31),
              focusedDay: _focusedDay,
              calendarFormat: _calendarFormat,
              selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
              eventLoader: (day) =>
                  _leaveEvents[DateTime(day.year, day.month, day.day)] ?? [],
              onDaySelected: (selectedDay, focusedDay) {
                setState(() {
                  _selectedDay = selectedDay;
                  _focusedDay = focusedDay;
                });
              },
              onFormatChanged: (format) {
                setState(() {
                  _calendarFormat = format;
                });
              },
              onPageChanged: (focusedDay) {
                _focusedDay = focusedDay;
              },
              calendarStyle: const CalendarStyle(
                markerDecoration: BoxDecoration(
                  color: Colors.purple,
                  shape: BoxShape.circle,
                ),
                todayDecoration: BoxDecoration(
                  color: Colors.blueAccent,
                  shape: BoxShape.circle,
                ),
                selectedDecoration: BoxDecoration(
                  color: Colors.green,
                  shape: BoxShape.circle,
                ),
              ),
              headerStyle: const HeaderStyle(
                formatButtonVisible: false,
                titleCentered: true,
              ),
            ),
           ),
          
          if (_selectedDay != null &&
              _leaveEvents[DateTime(_selectedDay!.year, _selectedDay!.month,
                      _selectedDay!.day)] != null)
             ..._leaveEvents[DateTime(_selectedDay!.year, _selectedDay!.month, _selectedDay!.day)]!
                  .map((event) => _buildLeaveRequestCard(event, isApproval: false))
        ],
      ),
    );
  }

  Widget _buildRequestsTab() {
    if (_leaveRequests.isEmpty) {
        return const Center(child: Text('No leave history found'));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _leaveRequests.length,
      itemBuilder: (context, index) {
        return _buildLeaveRequestCard(_leaveRequests[index], isApproval: false);
      },
    );
  }

  Widget _buildApprovalsTab() {
     if (_pendingApprovals.isEmpty) {
        return const Center(child: Text('No pending approvals'));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _pendingApprovals.length,
      itemBuilder: (context, index) {
        return _buildLeaveRequestCard(_pendingApprovals[index], isApproval: true);
      },
    );
  }

  Widget _buildLeaveRequestCard(Leave request, {required bool isApproval}) {
      final status = request.status.toString().split('.').last.replaceAll('LeaveStatus.', ''); // Handle string or enum
      final statusColor = _getStatusColor(status);
      final leaveType = request.type.toString().split('.').last.replaceAll('LeaveType.', ''); // Handle enum
      
      String dateRange = 'Date not available';
      try {
        final start = request.startDate;
        final end = request.endDate;
        dateRange = '${DateFormat('MMM dd').format(start)} - ${DateFormat('MMM dd').format(end)}';
      } catch (e) {
        dateRange = 'Invalid Date';
      }

      return Card(
        margin: const EdgeInsets.only(bottom: 12),
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: InkWell(
          onTap: () => isApproval ? _showApprovalDetails(request) : _showRequestDetails(request),
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isApproval ? Icons.person_outline : Icons.calendar_today,
                    color: statusColor,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        leaveType,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        dateRange,
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                      if (isApproval)
                         Padding(
                           padding: const EdgeInsets.only(top: 4.0),
                           child: Text('Employee ID: ${request.employeeId}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                         ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: statusColor.withValues(alpha: 0.3)),
                  ),
                  child: Text(
                    status.toUpperCase(),
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
  }


  Color _getStatusColor(String status) {
    if (status.toLowerCase().contains('approved')) return Colors.green;
    if (status.toLowerCase().contains('rejected')) return Colors.red;
    return Colors.orange;
  }

  void _showRequestDetails(Leave request) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('${request.type} Request'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildDetailRow('Status', request.status.toString()),
              _buildDetailRow('Start Date', DateFormat('MMM dd, yyyy').format(request.startDate)),
              _buildDetailRow('End Date', DateFormat('MMM dd, yyyy').format(request.endDate)),
              _buildDetailRow('Total Days', request.totalDays.toString()),
              const SizedBox(height: 16),
              const Text('Reason:',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              Text(request.reason),
              if (request.rejectionReason != null &&
                  request.rejectionReason!.isNotEmpty) ...[
                const SizedBox(height: 16),
                const Text('Approver Comments:',
                    style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
                Text(request.rejectionReason!),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  void _showApprovalDetails(Leave approval) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('${approval.type} Approval'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
               _buildDetailRow('Employee ID', approval.employeeId),
              _buildDetailRow('Start Date', DateFormat('MMM dd, yyyy').format(approval.startDate)),
              _buildDetailRow('End Date', DateFormat('MMM dd, yyyy').format(approval.endDate)),
              _buildDetailRow('Total Days', approval.totalDays.toString()),
              const SizedBox(height: 16),
              const Text('Reason:',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              Text(approval.reason),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => _approveLeave(approval.id, dialogContext),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
            child: const Text('Approve'),
          ),
          ElevatedButton(
            onPressed: () => _rejectLeave(approval.id, dialogContext),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            child: const Text('Reject'),
          ),
        ],
      ),
    );
  }

  void _approveLeave(String leaveId, [BuildContext? dialogContext]) {
    if (!mounted) return;
    final authService = Provider.of<AuthService>(context, listen: false);
    final user = authService.currentUser;
    if (user == null) return;

    if (dialogContext != null) {
      Navigator.pop(dialogContext);
    }

    _performApproveLeave(leaveId, user.id);
  }

  Future<void> _performApproveLeave(String leaveId, String userId) async {
    try {
      await _enhancedLeavesService.approveLeave(leaveId, userId, 'Approved');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Leave approved successfully'), backgroundColor: Colors.green),
        );
        _loadData();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error approving leave: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  void _rejectLeave(String leaveId, [BuildContext? dialogContext]) {
    if (!mounted) return;
    final authService = Provider.of<AuthService>(context, listen: false);
    final user = authService.currentUser;
    if (user == null) return;

    final commentsController = TextEditingController();
    showDialog(
        context: dialogContext ?? context,
        builder: (context) => AlertDialog(
          title: const Text('Reject Leave'),
          content: TextField(
            controller: commentsController,
            decoration: const InputDecoration(labelText: 'Reason for rejection', border: OutlineInputBorder()),
            maxLines: 3,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => _performRejectLeave(leaveId, user.id,
                  commentsController.text, context, this.context),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: const Text('Reject'),
            ),
          ],
        ),
      );
  }

  Future<void> _performRejectLeave(
      String leaveId,
      String userId,
      String comments,
      BuildContext dialogContext,
      BuildContext widgetContext) async {
    Navigator.pop(dialogContext);
    try {
      await _enhancedLeavesService.rejectLeave(leaveId, userId, comments);
      if (mounted) {
         if (mounted) {
           ScaffoldMessenger.of(widgetContext).showSnackBar(
             const SnackBar(content: Text('Leave rejected'), backgroundColor: Colors.orange),
           );
            _loadData();
         }
       
      }
    } catch (e) {
      if (mounted) {
         if (mounted) {
           ScaffoldMessenger.of(widgetContext).showSnackBar(
             SnackBar(content: Text('Error rejecting leave: $e')),
           );
         }
      }
    }
  }

  Future<void> _submitLeaveRequest(
      String type,
      DateTime start,
      DateTime end,
      String reason,
      String? approverId,
      BuildContext dialogContext) async {
    if (!mounted) {
      if (dialogContext.mounted) {
        Navigator.pop(dialogContext);
      }
      return;
    }
    final authService = Provider.of<AuthService>(context, listen: false);
    final user = authService.currentUser;
    if (user == null) return;

    if (dialogContext.mounted) {
      Navigator.pop(dialogContext); 
    } 
    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final totalDays = end.difference(start).inDays + 1;
      
      await _enhancedLeavesService.submitLeaveForApproval(
        employeeId: user.id,
        leaveType: type,
        startDate: start,
        endDate: end,
        totalDays: totalDays,
        reason: reason,
        approverId: approverId,
      );

      if (mounted) {
        Navigator.pop(context); // Close loading
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Leave request submitted successfully'), backgroundColor: Colors.green),
        );
        _loadData(); 
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context); // Close loading
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error submitting leave: $e')),
        );
      }
    }
  }

  void _showLeaveRequestDialog() {
    final authService = Provider.of<AuthService>(context, listen: false);
    final user = authService.currentUser;
    final bool requiresApprover = user != null && 
        user.role != UserRole.admin && 
        user.role != UserRole.hr;

    final leaveTypeController = TextEditingController(
      text: _corporateLeaveTypes.isNotEmpty ? _corporateLeaveTypes.first.id : '',
    );
    final reasonController = TextEditingController();
    DateTime? startDate;
    DateTime? endDate;
    String? selectedApproverId = _hrUsers.isNotEmpty ? _hrUsers.first['id'].toString() : null;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Request Leave'),
          content: SizedBox(
            width: 400,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    value: leaveTypeController.text.isNotEmpty ? leaveTypeController.text : null,
                    decoration: const InputDecoration(labelText: 'Leave Type', border: OutlineInputBorder()),
                    items: _corporateLeaveTypes.map((t) {
                      return DropdownMenuItem(value: t.id, child: Text(t.name));
                    }).toList(),
                    onChanged: (v) => setState(() => leaveTypeController.text = v ?? ''),
                  ),
                  const SizedBox(height: 16),
                  if (requiresApprover && _hrUsers.isNotEmpty) ...[
                    DropdownButtonFormField<String>(
                      value: selectedApproverId,
                      decoration: const InputDecoration(labelText: 'Approver (HR/Admin)', border: OutlineInputBorder()),
                      items: _hrUsers.map((hr) {
                        final name = '${hr['firstName'] ?? ''} ${hr['lastName'] ?? ''}'.trim();
                        final display = name.isEmpty ? (hr['email'] ?? hr['id'].toString()) : name;
                        return DropdownMenuItem(value: hr['id'].toString(), child: Text(display));
                      }).toList(),
                      onChanged: (v) => setState(() => selectedApproverId = v),
                    ),
                    const SizedBox(height: 16),
                  ],
                  TextFormField(
                    readOnly: true,
                    controller: TextEditingController(
                      text: startDate == null ? '' : DateFormat('MMM dd, yyyy').format(startDate!)
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Start Date',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.calendar_today),
                    ),
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: DateTime.now(),
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                      );
                      if (picked != null) setState(() => startDate = picked);
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    readOnly: true,
                    controller: TextEditingController(
                      text: endDate == null ? '' : DateFormat('MMM dd, yyyy').format(endDate!)
                    ),
                    decoration: const InputDecoration(
                      labelText: 'End Date',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.calendar_today),
                    ),
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: startDate ?? DateTime.now(),
                        firstDate: startDate ?? DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                      );
                      if (picked != null) setState(() => endDate = picked);
                    },
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: reasonController,
                    decoration: const InputDecoration(labelText: 'Reason', border: OutlineInputBorder()),
                    maxLines: 3,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (leaveTypeController.text.isEmpty || startDate == null || endDate == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Please fill all required fields')),
                  );
                  return;
                }
                if (requiresApprover && _hrUsers.isNotEmpty && selectedApproverId == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Please select an approver')),
                  );
                  return;
                }
                
                String? approverIdToPass = requiresApprover ? selectedApproverId : null;

                _submitLeaveRequest(
                  leaveTypeController.text,
                  startDate!,
                  endDate!,
                  reasonController.text,
                  approverIdToPass,
                  context,
                );
              },
              child: const Text('Submit'),
            ),
          ],
        ),
      ),
    );
  }
}

