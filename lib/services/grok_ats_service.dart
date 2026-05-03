import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:logger/logger.dart';

class GrokATSService {
  final Logger _logger = Logger();
  // Grok (xAI) API Endpoint (OpenAI compatible)
  final String _baseUrl = 'https://api.x.ai/v1/chat/completions';

  String get _apiKey => dotenv.env['XAI_API_KEY'] ?? '';

  Future<Map<String, dynamic>> analyzeResume(String resumeText, String jobDescription) async {
    if (_apiKey.isEmpty) {
      throw Exception('xAI API Key is missing. Please add XAI_API_KEY to your .env file.');
    }

    try {
      final prompt = _buildPrompt(resumeText, jobDescription);
      
      final response = await http.post(
        Uri.parse(_baseUrl),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_apiKey',
        },
        body: jsonEncode({
          'model': 'grok-2-latest',
          'messages': [
            {
              'role': 'system', 
              'content': 'You are an expert ATS (Applicant Tracking System) parser. You must strictly output valid JSON.'
            },
            {
              'role': 'user', 
              'content': prompt
            }
          ],
          'temperature': 0.2,
          'stream': false,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final content = data['choices'][0]['message']['content'];
        return _parseResponse(content);
      } else {
        throw Exception('Grok API Error: ${response.statusCode} ${response.body}');
      }
    } catch (e) {
      _logger.e('Error analyzing resume with Grok', error: e);
      rethrow;
    }
  }

  String _buildPrompt(String resumeText, String jobDescription) {
    return '''
You are an expert ATS (Applicant Tracking System) and Hiring Manager.
Your ONLY task is to strictly validate a candidate's resume **AGAINST THE SPECIFIC JOB DESCRIPTION BELOW**.

**CRITICAL INSTRUCTION**: Evaluate the resume based on how well it matches the provided Job Description.
- If the resume is for a **COMPLETELY UNRELATED** role (e.g., Sales resume for Engineering job), the score MUST be low (below 30).
- If the resume is for a **RELATED** role (e.g., Data Analyst for Data Scientist), judge strictly on the SKILL MATCH. Do not penalize heavily just for the title if the skills are present.

JOB DESCRIPTION (The Requirement):
---------------------------------------------------
$jobDescription
---------------------------------------------------

CANDIDATE RESUME (The Application):
---------------------------------------------------
$resumeText
---------------------------------------------------

Please provide a detailed analysis in the following JSON format ONLY (no markdown, just raw JSON).
Do NOT include ```json or ``` code blocks.

{
  "atsScore": <number 0-100>,
  "matchPercentage": <number 0-100>,
  "missingKeywords": ["keyword1", "keyword2", ...],
  "jobDescriptionKeywords": ["jd_keyword1", "jd_keyword2", ...],
  "suggestions": ["suggestion1", "suggestion2", ...],
  "feedback": "Strict feedback based on the JD...",
  "skillsFound": ["skill1", "skill2", ...]
}

Scoring Rules:
1. **atsScore**: 
   - 90-100: Perfect match (All critical skills + experience match).
   - 70-89: Good match (Most critical skills present).
   - 40-69: Partial match (Some skills present, but major gaps).
   - 0-39: Poor match (Irrelevant resume or missing core skills).
2. **matchPercentage**: Percentage of JD keywords found in the resume.
3. **missingKeywords**: List up to 10 critical keywords from the JD that are NOT in the resume.
4. **suggestions**: Specific advice to improve the resume for *this specific role*.

Analyze critically. Do not be lenient.
''';
  }

  Map<String, dynamic> _parseResponse(String responseText) {
    try {
      // Clean up potential markdown code blocks if Grok includes them despite instructions
      String cleaned = responseText.replaceAll('```json', '').replaceAll('```', '').trim();
      return jsonDecode(cleaned);
    } catch (e) {
      _logger.e('Failed to parse Grok response: $responseText', error: e);
      return {
        'atsScore': 0.0,
        'matchPercentage': 0.0,
        'missingKeywords': [],
        'suggestions': ['Error parsing AI response. Please try again.'],
        'feedback': 'Analysis failed due to malformed JSON from AI.',
        'skillsFound': []
      };
    }
  }
}
