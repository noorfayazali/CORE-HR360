
import 'package:flutter/material.dart';
import 'package:hr360/models/skill_management.dart';
import 'package:hr360/services/hrd_service.dart';
import 'package:hr360/theme/app_colors.dart';

class SkillGapAnalysisScreen extends StatefulWidget {
  final String employeeId;
  final String designation;

  const SkillGapAnalysisScreen({
    super.key,
    required this.employeeId,
    required this.designation,
  });

  @override
  State<SkillGapAnalysisScreen> createState() => _SkillGapAnalysisScreenState();
}

class _SkillGapAnalysisScreenState extends State<SkillGapAnalysisScreen> {
  final HrdService _service = HrdService();
  Map<String, int> _gapMap = {};
  List<Skill> _allSkills = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final gaps = await _service.getSkillGapAnalysis(widget.employeeId, widget.designation);
    final skills = await _service.getAllSkills();
    
    if (mounted) {
      if (gaps.isEmpty) {
        // If no gaps found (likely no data), let's simulate some for demo if it's empty
        // In real app, this would just be empty state.
      }
      
      setState(() {
        _gapMap = gaps;
        _allSkills = skills;
        _isLoading = false;
      });
    }
  }

  String _getSkillName(String id) {
    try {
      return _allSkills.firstWhere((s) => s.id == id).name;
    } catch (_) {
      return 'Unknown Skill';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Skill Gap Analysis'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _gapMap.isEmpty
              ? _buildEmptyState()
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _gapMap.length,
                  itemBuilder: (context, index) {
                    final skillId = _gapMap.keys.elementAt(index);
                    final gap = _gapMap[skillId]!;
                    
                    return Card(
                      child: ListTile(
                        title: Text(_getSkillName(skillId)),
                        subtitle: Text(
                          gap < 0 ? 'Deficit: $gap levels' : 'Adequate / Surplus',
                          style: TextStyle(
                            color: gap < 0 ? Colors.red : Colors.green,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        leading: Icon(
                          gap < 0 ? Icons.warning : Icons.check_circle,
                          color: gap < 0 ? Colors.red : Colors.green,
                        ),
                        trailing: gap < 0
                            ? ElevatedButton(
                                onPressed: () {
                                  // Suggest training
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Training Suggested')),
                                  );
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: Colors.white,
                                ),
                                child: const Text('Train'),
                              )
                            : null,
                      ),
                    );
                  },
                ),
    );
  }

  Widget _buildEmptyState() {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.analytics, size: 60, color: Colors.grey),
          SizedBox(height: 16),
          Text(
            'No Gap Analysis Data',
            style: TextStyle(fontSize: 18, color: Colors.grey),
          ),
          Text('Define role requirements and update employee skills to see analysis.'),
        ],
      ),
    );
  }
}
