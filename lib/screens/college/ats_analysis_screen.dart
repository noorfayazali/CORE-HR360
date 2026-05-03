import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:hr360/services/college_placement_service.dart';
import 'package:provider/provider.dart';
import 'package:hr360/services/auth_service.dart';
import 'dart:convert';

class ATSAnalysisScreen extends StatefulWidget {
  const ATSAnalysisScreen({super.key});

  @override
  State<ATSAnalysisScreen> createState() => _ATSAnalysisScreenState();
}

class _ATSAnalysisScreenState extends State<ATSAnalysisScreen> {
  final CollegePlacementService _service = CollegePlacementService();
  final TextEditingController _jobDescriptionController = TextEditingController();
  
  String? _selectedFilePath;
  String? _fileName;
  String _selectedRole = 'Flutter Developer';
  bool _isAnalyzing = false;
  Map<String, dynamic>? _result;

  final List<String> _roles = [
    // Technical Roles
    'Software Engineer',
    'Flutter Developer',
    'React Native Developer',
    'Frontend Developer',
    'Backend Developer',
    'Full Stack Developer',
    'Data Scientist',
    'Data Analyst',
    'Machine Learning Engineer',
    'DevOps Engineer',
    'Cloud Architect',
    'Cybersecurity Analyst',
    'QA Engineer / Tester',
    'UI/UX Designer',
    'Product Manager',
    'Database Administrator',
    'Network Engineer',
    
    // Non-Technical Roles
    'Human Resources (HR) Manager',
    'Talent Acquisition Specialist',
    'Marketing Manager',
    'Digital Marketing Specialist',
    'Content Writer',
    'Sales Executive',
    'Business Development Executive',
    'Business Analyst',
    'Project Manager',
    'Operations Manager',
    'Customer Support Executive',
    'Accountant / Finance Manager',
    'Graphic Designer',
    'Administrative Assistant',
  ];

  @override
  void dispose() {
    _jobDescriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(
       type: FileType.custom,
       allowedExtensions: ['pdf', 'docx', 'txt'],
    );
    if (result != null) {
      setState(() {
        _selectedFilePath = result.files.single.path;
        _fileName = result.files.single.name;
        _result = null; // Reset previous result
      });
    }
  }

  Future<void> _analyze() async {
    if (_selectedFilePath == null) return;
    
    // Validate Job Description if provided
    if (_jobDescriptionController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please provide a Job Description for accurate AI analysis.')));
      return; 
    }

    final userId = Provider.of<AuthService>(context, listen: false).currentUser?.id;
    if (userId == null) return;

    setState(() => _isAnalyzing = true);

    try {
      final analysis = await _service.analyzeResume(
        userId, 
        _selectedFilePath!, 
        _selectedRole,
        jobDescription: _jobDescriptionController.text.trim(),
      );
      setState(() {
        _result = analysis;
        _isAnalyzing = false;
      });
    } catch (e) {
      setState(() => _isAnalyzing = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('AI Resume Validator'), backgroundColor: Colors.indigo),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildUploadSection(),
            const SizedBox(height: 24),
            if (_isAnalyzing) 
              const Center(child: Column(children: [CircularProgressIndicator(), SizedBox(height: 16), Text('AI is validating resume against Job Description...')]))
            else if (_result != null)
              _buildResultsSection(),
          ],
        ),
      ),
    );
  }

  Widget _buildUploadSection() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            DropdownButtonFormField<String>(
              initialValue: _selectedRole,
              decoration: const InputDecoration(
                labelText: 'Job Title / Role',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.work),
              ),
              items: _roles.map((r) => DropdownMenuItem(value: r, child: Text(r))).toList(),
              onChanged: (val) => setState(() => _selectedRole = val!),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _jobDescriptionController,
              maxLines: 5,
              decoration: const InputDecoration(
                labelText: 'Paste Job Description Here',
                hintText: 'Paste the full job description to validate the resume against...',
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
                prefixIcon: Padding(
                  padding: EdgeInsets.only(bottom: 80), // Align icon to top
                  child: Icon(Icons.description),
                ),
              ),
            ),
            const SizedBox(height: 16),
            InkWell(
              onTap: _pickFile,
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey, style: BorderStyle.solid),
                  borderRadius: BorderRadius.circular(12),
                  color: Colors.grey[100],
                ),
                child: Column(
                  children: [
                    Icon(Icons.cloud_upload, size: 48, color: Colors.indigo),
                    const SizedBox(height: 8),
                    Text(
                      _fileName ?? 'Tap to Upload Resume (PDF/DOCX/TXT)',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: _fileName != null ? Colors.green : Colors.black54,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _selectedFilePath != null && !_isAnalyzing ? _analyze : null,
                style: ElevatedButton.styleFrom(backgroundColor: Colors.indigo),
                child: const Text('Validate Resume with AI', style: TextStyle(color: Colors.white, fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultsSection() {
    final atsScore = (_result!['atsScore'] as num).toDouble();
    final matchScore = (_result!['matchPercentage'] as num).toDouble();
    final missingKeywords = jsonDecode(_result!['missingKeywords']) as List;
    final suggestions = jsonDecode(_result!['suggestions']) as List;
    final linkValidation = (_result!['linkValidation'] as List?)?.cast<Map<String, dynamic>>();

    return Column(
      children: [
        Row(
          children: [
             Expanded(child: _buildScoreCard('ATS Score', atsScore, Colors.blue)),
             const SizedBox(width: 16),
             Expanded(child: _buildScoreCard('Keyword Match', matchScore, Colors.orange)),
          ],
        ),
        const SizedBox(height: 24),
        _buildSectionHeader('Missing Keywords'),
        Wrap(
          spacing: 8,
          children: missingKeywords.map((k) => Chip(
            label: Text(k),
            backgroundColor: Colors.red[50],
            labelStyle: const TextStyle(color: Colors.red),
            avatar: const Icon(Icons.warning, size: 16, color: Colors.red),
          )).toList(),
        ),
        const SizedBox(height: 24),
        _buildSectionHeader('Improvement Suggestions'),
        ...suggestions.map((s) => Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
             leading: const Icon(Icons.lightbulb, color: Colors.amber),
             title: Text(s.toString()),
          ),
        )),
        const SizedBox(height: 24),
        if (linkValidation != null && linkValidation.isNotEmpty) ...[
          _buildSectionHeader('Link Validation'),
          Card(
            child: Column(
              children: linkValidation.map((link) {
                final url = link['url'] as String;
                final isValid = link['isValid'] as bool;
                final statusCode = link['statusCode'];
                final error = link['error'];

                return ListTile(
                  leading: Icon(
                    isValid ? Icons.check_circle : Icons.error,
                    color: isValid ? Colors.green : Colors.red,
                  ),
                  title: Text(
                    url, 
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: isValid ? Colors.black87 : Colors.red,
                      decoration: isValid ? null : TextDecoration.lineThrough,
                    ),
                  ),
                  subtitle: Text(
                    isValid 
                      ? 'Valid Link (${statusCode ?? "OK"})' 
                      : 'Invalid Link (${statusCode ?? error ?? "Unknown Error"})',
                    style: TextStyle(color: isValid ? Colors.green : Colors.red),
                  ),
                  dense: true,
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 24),
        ],
        const SizedBox(height: 24),
        TextButton.icon(
          icon: const Icon(Icons.bug_report, size: 16, color: Colors.grey),
          label: const Text('Debug: View Extracted Resume Text', style: TextStyle(color: Colors.grey)),
          onPressed: () {
              showDialog(context: context, builder: (_) => AlertDialog(
                title: const Text('Extracted Resume Text (Preview)'),
                content: SingleChildScrollView(
                  child: Text(_result!['extractedTextPreview'] ?? 'No preview available.'),
                ),
                actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))],
              ));
          },
        ),
      ],
    );
  }

  Widget _buildScoreCard(String title, double score, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                height: 80,
                width: 80,
                child: CircularProgressIndicator(
                  value: score / 100,
                  strokeWidth: 8,
                  backgroundColor: Colors.white,
                  valueColor: AlwaysStoppedAnimation(color),
                ),
              ),
              Text('${score.toInt()}%', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color)),
            ],
          ),
          const SizedBox(height: 12),
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
  
  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      ),
    );
  }
}
