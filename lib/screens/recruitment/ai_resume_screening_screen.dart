import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:hr360/services/unified_database_service.dart';
import 'package:hr360/services/ats_analysis_service.dart';
import 'package:sqflite/sqflite.dart';

class AIResumeScreeningScreen extends StatefulWidget {
  const AIResumeScreeningScreen({super.key});

  @override
  State<AIResumeScreeningScreen> createState() => _AIResumeScreeningScreenState();
}

class _AIResumeScreeningScreenState extends State<AIResumeScreeningScreen> {
  final _formKey = GlobalKey<FormState>();
  
  // Controllers
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _experienceController = TextEditingController();
  
  // State
  String? _selectedRole;
  final List<String> _selectedSkills = [];
  PlatformFile? _resumeFile;
  bool _isLoading = false;
  
  // Options
  final Map<String, List<String>> _roleSkillsMap = {
    'Software Engineer': ['Java', 'Python', 'C++', 'Git', 'Data Structures', 'Algorithms', 'SQL'],
    'Frontend Developer': ['React', 'Angular', 'Vue.js', 'HTML/CSS', 'JavaScript', 'TypeScript', 'Tailwind'],
    'Backend Developer': ['Node.js', 'Python', 'Java', 'Go', 'SQL', 'REST APIs', 'AWS', 'Docker'],
    'Full Stack Developer': ['React', 'Node.js', 'SQL', 'MongoDB', 'AWS', 'TypeScript', 'Docker'],
    'Mobile Engineer': ['Flutter', 'Dart', 'Swift', 'Kotlin', 'React Native', 'Firebase'],
    'Product Manager': ['Agile', 'Scrum', 'Jira', 'Product Strategy', 'Roadmapping', 'Analytics'],
    'Data Scientist': ['Python', 'SQL', 'Machine Learning', 'Data Analysis', 'Tableau', 'R', 'TensorFlow'],
    'UX Designer': ['Figma', 'Adobe XD', 'Sketch', 'Wireframing', 'Prototyping', 'User Research'],
    'DevOps Engineer': ['Docker', 'Kubernetes', 'AWS', 'CI/CD', 'Linux', 'Jenkins', 'Terraform'],
    'HR Manager': ['Recruitment', 'Employee Relations', 'Performance Management', 'HRIS', 'Communication'],
    'QA Engineer': ['Selenium', 'Cypress', 'Manual Testing', 'Automated Testing', 'Jira', 'API Testing'],
    'Business Analyst': ['SQL', 'Excel', 'Requirements Gathering', 'Visio', 'Agile', 'Data Mapping'],
    'Security Engineer': ['Cybersecurity', 'Network Security', 'Penetration Testing', 'Cryptography'],
    'Cloud Architect': ['AWS', 'Azure', 'GCP', 'Virtualization', 'Networking', 'Security'],
    'Marketing Manager': ['SEO', 'Content Marketing', 'Social Media', 'Google Analytics', 'Campaign'],
    'Sales Manager': ['CRM', 'B2B Sales', 'Negotiation', 'Lead Generation', 'Account Management'],
  };
  
  late final List<String> _jobRoles = _roleSkillsMap.keys.toList();
  late List<String> _availableSkills;

  @override
  void initState() {
    super.initState();
    _selectedRole = _jobRoles.first;
    _availableSkills = _roleSkillsMap[_selectedRole] ?? [];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('AI Resume Screening')),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator())
        : SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildSectionTitle('Candidate Details'),
                  TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'Candidate Name',
                      prefixIcon: Icon(Icons.person),
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) => v?.isEmpty ?? true ? 'Required' : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _emailController,
                    decoration: const InputDecoration(
                      labelText: 'Email Address',
                      prefixIcon: Icon(Icons.email),
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) => v?.isEmpty ?? true ? 'Required' : null,
                  ),
                  const SizedBox(height: 24),
                  
                  _buildSectionTitle('Job Requirements'),
                  DropdownButtonFormField<String>(
                    // Fixed: value -> initialValue
                    initialValue: _selectedRole,
                    decoration: const InputDecoration(
                      labelText: 'Job Role',
                      prefixIcon: Icon(Icons.work),
                      border: OutlineInputBorder(),
                    ),
                    items: _jobRoles.map((r) => DropdownMenuItem(value: r, child: Text(r))).toList(),
                    onChanged: (v) {
                      if (v != null) {
                        setState(() {
                          _selectedRole = v;
                          _availableSkills = _roleSkillsMap[v] ?? [];
                          _selectedSkills.clear(); // Important to clear previous role's selected skills
                        });
                      }
                    },
                    validator: (v) => v == null ? 'Required' : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _experienceController,
                    decoration: const InputDecoration(
                      labelText: 'Experience (Years)',
                      prefixIcon: Icon(Icons.timeline),
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                    validator: (v) => v?.isEmpty ?? true ? 'Required' : null,
                  ),
                  const SizedBox(height: 16),
                  const Text('Required Skills:', style: TextStyle(fontWeight: FontWeight.bold)),
                  Wrap(
                    spacing: 8.0,
                    children: _availableSkills.map((skill) {
                      final isSelected = _selectedSkills.contains(skill);
                      return FilterChip(
                        label: Text(skill),
                        selected: isSelected,
                        onSelected: (selected) {
                          setState(() {
                            if (selected) {
                              _selectedSkills.add(skill);
                            } else {
                              _selectedSkills.remove(skill);
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),
                  if (_selectedSkills.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(top: 8.0),
                      child: Text('Please select at least one skill', style: TextStyle(color: Colors.red, fontSize: 12)),
                    ),
                  
                  const SizedBox(height: 24),
                  _buildSectionTitle('Resume Upload'),
                  Container(
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: ListTile(
                      leading: const Icon(Icons.upload_file),
                      title: Text(_resumeFile?.name ?? 'Upload Resume (PDF/TXT)'),
                      subtitle: _resumeFile != null ? Text('${(_resumeFile!.size / 1024).toStringAsFixed(1)} KB') : null,
                      trailing: IconButton(
                        icon: const Icon(Icons.attach_file),
                        onPressed: _pickResume,
                      ),
                      onTap: _pickResume,
                    ),
                  ),
                  if (_resumeFile == null)
                     const Padding(
                      padding: EdgeInsets.only(top: 8.0),
                      child: Text('Resume is required', style: TextStyle(color: Colors.red, fontSize: 12)),
                    ),
                  
                  const SizedBox(height: 32),
                  FilledButton(
                    onPressed: _submitScreening,
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.all(16),
                    ),
                    child: const Text('Analyze Resume'),
                  ),
                ],
              ),
            ),
          ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.bold,
          color: Theme.of(context).primaryColor,
        ),
      ),
    );
  }

  Future<void> _pickResume() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'txt'],
    );
    if (result != null) {
      setState(() => _resumeFile = result.files.first);
    }
  }

  Future<void> _submitScreening() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedSkills.isEmpty || _resumeFile == null) {
      // Show snackbar
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please complete all fields and upload a resume')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Simulate ID generation
      final id = DateTime.now().millisecondsSinceEpoch.toString();
      
      // 1. Analyze with ATS Engine
      final atsService = ATSAnalysisService();
      final analysis = await atsService.analyzeResume(
        filePath: _resumeFile!.path!,
        targetRole: _selectedRole!,
      );

      final atsScore = analysis['atsScore'] as double; // 0-100
      final breakdown = analysis['breakdown'] as Map<String, dynamic>;
      
      // Map to existing schema
      final skillMatch = breakdown['breakdown']['skillsRelevance'] as double;
      final expMatch = breakdown['breakdown']['experienceRelevance'] as double;
      final overall = atsScore / 100.0; // Normalize 0-100 to 0.0-1.0

      String result = 'Hold';
      if (overall > 0.7) { // Lowered threshold slightly for realism
        result = 'Shortlisted';
      } else if (overall < 0.4) {
        result = 'Rejected';
      }

      // Save to DB - Wait for database to be ready before accessing it
      final db = await UnifiedDatabaseService().database;
      await db.insert('candidates', {
        'id': id,
        'email': _emailController.text,
        'first_name': _nameController.text.split(' ').first,
        'last_name': _nameController.text.split(' ').length > 1 ? _nameController.text.split(' ').last : '',
        'skills': _selectedSkills.join(','),
        'experience_years': int.parse(_experienceController.text),
        'resume_path': _resumeFile!.path,
        'created_at': DateTime.now().toIso8601String(),
      }, conflictAlgorithm: ConflictAlgorithm.replace); // Simple upsert for demo

      await db.insert('resume_screenings', {
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'candidate_id': id,
        'job_role': _selectedRole!,
        'required_skills': _selectedSkills.join(','),
        'resume_path': _resumeFile!.path,
        'skill_match_score': skillMatch,
        'experience_match_score': expMatch,
        'overall_score': overall,
        'recommendation': result,
        'screened_at': DateTime.now().toIso8601String(),
        'status': 'completed'
      });

      final linkValidation = (analysis['linkValidation'] as List<dynamic>?)?.cast<Map<String, dynamic>>();

      if (mounted) {
        _showResultDialog(result, overall, linkValidation);
      }
    } catch (e) {
      if (mounted) {
         ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showResultDialog(String result, double score, List<Map<String, dynamic>>? linkValidation) {
    Color color = Colors.orange;
    IconData icon = Icons.pause_circle;
    if (result == 'Shortlisted') {
      color = Colors.green;
      icon = Icons.check_circle;
    } else if (result == 'Rejected') {
      color = Colors.red;
      icon = Icons.cancel;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            Icon(icon, color: color),
            const SizedBox(width: 8),
            Text(result, style: TextStyle(color: color)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Analysis Complete for ${_nameController.text}'),
            const SizedBox(height: 16),
            _buildScoreRow('Overall Score', '${(score * 100).toInt()}%'),
            _buildScoreRow('Skill Match', 'High'), // Mock
            _buildScoreRow('Experience', 'Matched'),
            if (linkValidation != null && linkValidation.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Text('Link Validation', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Container(
                constraints: const BoxConstraints(maxHeight: 150),
                child: SingleChildScrollView(
                  child: Column(
                    children: linkValidation.map((link) {
                      final url = link['url'] as String;
                      final isValid = link['isValid'] as bool;
                      final statusCode = link['statusCode'];
                      
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2.0),
                        child: Row(
                          children: [
                            Icon(
                              isValid ? Icons.check_circle : Icons.error,
                              color: isValid ? Colors.green : Colors.red,
                              size: 16,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                url,
                                style: const TextStyle(fontSize: 12),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                             if (statusCode != null)
                              Text(
                                ' ($statusCode)',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: isValid ? Colors.grey : Colors.red,
                                ),
                              ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
               Navigator.pop(ctx); // Close dialog
               Navigator.pop(context); // Go back to board
            }, 
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildScoreRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
