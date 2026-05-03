import 'package:hr360/services/unified_database_service.dart';
import 'dart:convert';
import 'package:hr360/services/ats_analysis_service.dart';
import 'package:uuid/uuid.dart';
import 'package:hr360/services/gemini_ats_service.dart';
import 'package:hr360/services/grok_ats_service.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'dart:io';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'package:archive/archive_io.dart';
// import 'package:flutter/services.dart';

class CollegePlacementService {
  final UnifiedDatabaseService _db = UnifiedDatabaseService();
  final _uuid = const Uuid();
  final GeminiATSService _geminiService = GeminiATSService();
  final GrokATSService _grokService = GrokATSService();

  // --- ATS Features ---

  Future<Map<String, dynamic>?> getLatestATSScore(String userId) async {
    final db = await _db.database;
    final result = await db.query(
      'ats_resumes',
      where: 'userId = ?',
      whereArgs: [userId],
      orderBy: 'uploadedAt DESC',
      limit: 1,
    );
    if (result.isNotEmpty) {
      return result.first;
    }
    return null;
  }

  Future<Map<String, dynamic>> analyzeResume(String userId, String filePath, String role, {String? jobDescription}) async {
    Map<String, dynamic> analysisResult;
    String? resumeText; // Moved declaration here

    if (jobDescription != null && jobDescription.isNotEmpty) {
      try {
        resumeText = await _extractTextFromFile(filePath);
        // Debug prints removed to prevent terminal log spam/parsing errors
        
        // Prepend the Role to the Job Description to ensure the AI considers the specific Job Title
        // This fixes the issue where changing the dropdown title didn't change the score if the description text remained the same.
        final String fullJobDescription = 'TARGET JOB TITLE: $role\n\nJOB DESCRIPTION DETAILS:\n$jobDescription';

        // Priority: Check if Grok API Key is available, use it. Else use Gemini.
        if (dotenv.env['XAI_API_KEY'] != null && dotenv.env['XAI_API_KEY']!.isNotEmpty) {
           analysisResult = await _grokService.analyzeResume(resumeText, fullJobDescription);
        } else {
           analysisResult = await _geminiService.analyzeResume(resumeText, fullJobDescription);
        }
      } catch (e) {
        // Fallback to Gemini if Grok failed or if Extraction failed
        
        // If it was an extraction error, resumeText might be null.
        // We will try to let the ATS Service handle it (it has fallbacks).
        
        if (resumeText == null) {
             final atsService = ATSAnalysisService();
             analysisResult = await atsService.analyzeResume(
                filePath: filePath,
                targetRole: role,
             );
        } else if (e.toString().contains('Grok API Error')) {
          try {
             analysisResult = await _geminiService.analyzeResume(resumeText, jobDescription);
          } catch (geminiError) {
             final atsService = ATSAnalysisService();
             analysisResult = await atsService.analyzeResume(
              filePath: filePath,
              targetRole: role,
              resumeText: resumeText,
             );
          }
        } else {
           // General fallback
           final atsService = ATSAnalysisService();
           analysisResult = await atsService.analyzeResume(
              filePath: filePath,
              targetRole: role,
              resumeText: resumeText,
           );
        }
      }
    } else {
      final atsService = ATSAnalysisService();
      analysisResult = await atsService.analyzeResume(
        filePath: filePath,
        targetRole: role,
      );
    }

    // Ensure resumeText is populated from analysis result if it was null (e.g. extraction fallback in ATS Service)
    if (resumeText == null && analysisResult.containsKey('extractedText')) {
      resumeText = analysisResult['extractedText'];
    }

    final record = {
      'id': _uuid.v4(),
      'userId': userId,
      'fileName': filePath.split('/').last,
      'filePath': filePath,
      'atsScore': analysisResult['atsScore'],
      'matchPercentage': analysisResult['matchPercentage'],
      'skillsFound': analysisResult['skillsFound'] is String ? analysisResult['skillsFound'] : jsonEncode(analysisResult['skillsFound']),
      'missingKeywords': analysisResult['missingKeywords'] is String ? analysisResult['missingKeywords'] : jsonEncode(analysisResult['missingKeywords']),
      'suggestions': analysisResult['suggestions'] is String ? analysisResult['suggestions'] : jsonEncode(analysisResult['suggestions']),
      'uploadedAt': DateTime.now().toIso8601String(),
      'extractedTextPreview': resumeText != null && resumeText.length > 200 ? resumeText.substring(0, 200) + '...' : resumeText,
      'linkValidation': analysisResult.containsKey('linkValidation') 
          ? analysisResult['linkValidation'] 
          : (resumeText != null ? await ATSAnalysisService().validateLinks(resumeText) : []),
    };

    final db = await _db.database;
    // We don't save extractedTextPreview to DB to save space, but we return it for UI session
    // Actually, 'ats_resumes' table might not have this column, so let's only return it in the map, not insert it if the schema prohibits.
    // Assuming 'ats_resumes' is flexible or we just return it. 
    // SAFEST: Insert strict fields, return augmented map.
    
    await db.insert('ats_resumes', {
      'id': record['id'],
      'userId': record['userId'],
      'fileName': record['fileName'],
      'filePath': record['filePath'],
      'atsScore': record['atsScore'],
      'matchPercentage': record['matchPercentage'],
      'skillsFound': record['skillsFound'],
      'missingKeywords': record['missingKeywords'],
      'suggestions': record['suggestions'],
      'uploadedAt': record['uploadedAt'],
    });
    
    return record;
  }

  // --- Mock Interview Features ---

  Future<List<Map<String, dynamic>>> getInterviewHistory(String userId) async {
    final db = await _db.database;
    return await db.query(
      'mock_interviews',
      where: 'userId = ?',
      whereArgs: [userId],
      orderBy: 'completedAt DESC',
    );
  }
  
  Future<Map<String, String>> getUnlockStatus(String userId) async {
     // Default Status
     Map<String, String> status = {
       'L1': 'unlocked',
       'L2': 'locked',
       'L3': 'locked',
       'L4': 'locked',
     };
     
     final history = await getInterviewHistory(userId);
     
     // Check L1
     bool l1Passed = history.any((i) => i['level'] == 'L1' && i['status'] == 'passed');
     if (l1Passed) status['L2'] = 'unlocked';
     
     // Check L2
     bool l2Passed = history.any((i) => i['level'] == 'L2' && i['status'] == 'passed');
     if (l2Passed) status['L3'] = 'unlocked';
     
     // Check L3
     bool l3Passed = history.any((i) => i['level'] == 'L3' && i['status'] == 'passed');
     if (l3Passed) status['L4'] = 'unlocked';

     // If already passed, set status to passed
     if (l1Passed) status['L1'] = 'passed';
     if (l2Passed) status['L2'] = 'passed';
     if (l3Passed) status['L3'] = 'passed';
     // L4 check...
     
     return status;
  }

  Future<Map<String, dynamic>> completeInterview(String userId, String level, double score) async {
    final status = score >= 70 ? 'passed' : 'failed';
    final feedback = score >= 70 
        ? 'Great job! You demonstrated strong understanding.' 
        : 'You need to work on your confidence and technical depth.';

    final record = {
      'id': _uuid.v4(),
      'userId': userId,
      'level': level,
      'status': status,
      'overallScore': score,
      'feedback': jsonEncode({'summary': feedback}),
      'completedAt': DateTime.now().toIso8601String(),
    };
    
    final db = await _db.database;
    await db.insert('mock_interviews', record);
    return record;
  }

  Future<String> _extractTextFromFile(String filePath) async {
    final file = File(filePath);
    if (!await file.exists()) {
      throw Exception('File not found at path: $filePath');
    }

    final ext = filePath.split('.').last.toLowerCase();
    
    try {
      if (ext == 'pdf') {
        final List<int> bytes = await file.readAsBytes();
        final PdfDocument document = PdfDocument(inputBytes: bytes);
        String text = PdfTextExtractor(document).extractText();
        document.dispose();
        
        // Cleanup extra whitespace often found in PDF extraction
        // String rawText = text; // Unused
        text = text.replaceAll(RegExp(r'\s+'), ' ').trim();
        // Debug prints removed
        
        if (text.isEmpty || text.length < 1) { // Accept almost ANY text
           throw Exception('Extracted text is too short (length: ${text.length}). Ensure PDF is text-based.');
        }
        return text;
      } else if (ext == 'docx') {
        final List<int> bytes = await file.readAsBytes();
        final archive = ZipDecoder().decodeBytes(bytes);
        
        // Find document.xml which contains the text content
        final ArchiveFile? documentXml = archive.findFile('word/document.xml');
        if (documentXml == null) {
          return 'Invalid DOCX file structure.';
        }
        
        final content = utf8.decode(documentXml.content as List<int>);
        
        // Extract text from XML. Basic regex: remove tags.
        // Replace </w:p> and <w:br/> with newlines first to preserve paragraph structure
        String text = content.replaceAll(RegExp(r'</w:p>'), '\n');
        text = text.replaceAll(RegExp(r'<w:br/>'), '\n');
        text = text.replaceAll(RegExp(r'<[^>]*>'), '');
        
        // Further cleanup
        text = text.replaceAll(RegExp(r'\s+'), ' ').trim();
        if (text.isEmpty || text.length < 50) {
           throw Exception('Extracted text is too short or empty. Ensure the DOCX file contains readable text.');
        }
        return text;
      } else if (ext == 'txt') {
        return await file.readAsString();
      } else {
        // Fallback or binary check
        return 'Unsupported file format: .$ext. Please use PDF, DOCX, or TXT.';
      }
    } catch (e) {
      // print("DEBUG: Extraction Error: $e");
      throw Exception('Failed to extract text from $ext file: $e');
    }
  }
}
