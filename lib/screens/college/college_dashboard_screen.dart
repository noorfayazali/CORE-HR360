import 'package:flutter/material.dart';
import 'package:hr360/routes/app_routes.dart';
import 'package:hr360/services/college_placement_service.dart';
import 'package:provider/provider.dart';
import 'package:hr360/services/auth_service.dart';
import 'package:hr360/services/navigation_service.dart';

class CollegeDashboardScreen extends StatefulWidget {
  const CollegeDashboardScreen({super.key});

  @override
  State<CollegeDashboardScreen> createState() => _CollegeDashboardScreenState();
}

class _CollegeDashboardScreenState extends State<CollegeDashboardScreen> {
  final CollegePlacementService _service = CollegePlacementService();
  Map<String, dynamic>? _atsData;
  Map<String, String>? _interviewStatus;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final userId = Provider.of<AuthService>(context, listen: false).currentUser?.id;
    if (userId == null) return;

    final ats = await _service.getLatestATSScore(userId);
    final status = await _service.getUnlockStatus(userId);

    if (mounted) {
      setState(() {
        _atsData = ats;
        _interviewStatus = status;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Placement Readiness'),
        backgroundColor: Colors.indigo,
        actions: [
          TextButton.icon(
            onPressed: () {
               // Logout and switch back to module selection
               NavigationService.instance.logout();
            },
            icon: const Icon(Icons.logout, color: Colors.white),
            label: const Text('Logout', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildATSSection(),
            const SizedBox(height: 24),
            Text(
              'Mock Interview Levels',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            _buildInterviewLevelCard('L1', 'Screening & Basics', Colors.blue, _interviewStatus?['L1'] ?? 'locked'),
            _buildInterviewLevelCard('L2', 'Technical Round', Colors.orange, _interviewStatus?['L2'] ?? 'locked'),
            _buildInterviewLevelCard('L3', 'Advanced Scenario', Colors.purple, _interviewStatus?['L3'] ?? 'locked'),
            _buildInterviewLevelCard('L4', 'HR & Behavioral', Colors.green, _interviewStatus?['L4'] ?? 'locked'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.pushNamed(context, AppRoutes.atsAnalysis).then((_) => _loadData()),
        label: const Text('Scan Resume'),
        icon: const Icon(Icons.document_scanner),
        backgroundColor: Colors.indigo,
      ),
    );
  }

  Widget _buildATSSection() {
    final score = _atsData?['atsScore']?.toInt() ?? 0;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [Colors.indigo, Colors.indigoAccent]),
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 10, offset: Offset(0, 4))],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Resume ATS Score', style: TextStyle(color: Colors.white70, fontSize: 16)),
                const SizedBox(height: 8),
                Text(
                  '$score/100',
                  style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  score > 70 ? 'Ready for Application' : 'Needs Improvement',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          CircularProgressIndicator(
            value: score / 100,
            backgroundColor: Colors.white24,
            valueColor: const AlwaysStoppedAnimation(Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _buildInterviewLevelCard(String level, String title, Color color, String status) {
    final isLocked = status == 'locked';
    final isPassed = status == 'passed';
    
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: isLocked ? 1 : 4,
      color: isLocked ? Colors.grey[200] : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: isLocked ? Colors.grey : color,
          child: Text(level, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        ),
        title: Text(
          title, 
          style: TextStyle(
            fontWeight: FontWeight.bold, 
            color: isLocked ? Colors.grey : Colors.black87
          )
        ),
        subtitle: Text(
           isPassed ? 'Completed - Passed' : (isLocked ? 'Locked (Complete previous level)' : 'Unlocked - Ready to Start'),
           style: TextStyle(color: isPassed ? Colors.green : Colors.grey[700]),
        ),
        trailing: isLocked 
            ? const Icon(Icons.lock, color: Colors.grey)
            : (isPassed 
                ? const Icon(Icons.check_circle, color: Colors.green)
                : const Icon(Icons.play_arrow, color: Colors.indigo)),
        onTap: isLocked ? null : () => _showRoleSelectionDialog(level),
      ),
    );
  }

  void _showRoleSelectionDialog(String level) {
    final roles = ['Software Engineer', 'Data Scientist', 'Product Manager', 'QA Engineer', 'DevOps Engineer', 'UI/UX Designer'];
    String selectedRole = roles[0];
    final customRoleController = TextEditingController();
    bool isCustom = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: const Text('Select Job Role'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Choose the role you are interviewing for, so the AI can tailor the questions.'),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: isCustom ? 'Other' : selectedRole,
                  items: [
                    ...roles.map((r) => DropdownMenuItem(value: r, child: Text(r))),
                    const DropdownMenuItem(value: 'Other', child: Text('Other (Type manually)')),
                  ],
                  onChanged: (val) {
                    setState(() {
                      if (val == 'Other') {
                        isCustom = true;
                      } else {
                        isCustom = false;
                        selectedRole = val!;
                      }
                    });
                  },
                  decoration: const InputDecoration(labelText: 'Job Role'),
                ),
                if (isCustom)
                  Padding(
                    padding: const EdgeInsets.only(top: 12.0),
                    child: TextField(
                      controller: customRoleController,
                      decoration: const InputDecoration(labelText: 'Enter Role Name'),
                    ),
                  ),
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
              FilledButton(
                onPressed: () {
                  final finalRole = isCustom ? customRoleController.text.trim() : selectedRole;
                  if (finalRole.isEmpty) return;
                  
                  Navigator.pop(ctx);
                  // Navigate with Role
                  Navigator.pushNamed(
                    context, 
                    AppRoutes.mockInterview, 
                    arguments: {'level': level, 'role': finalRole}
                  ).then((_) => _loadData());
                },
                child: const Text('Start Interview'),
              ),
            ],
          );
        }
      ),
    );
  }
}
