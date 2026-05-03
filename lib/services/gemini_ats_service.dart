import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'dart:convert';
import 'package:logger/logger.dart';

class GeminiATSService {
  final Logger _logger = Logger();
  late GenerativeModel _model;
  
  // Use the same key as the Interview Service
  String get _apiKey => dotenv.env['GEMINI_API_KEY'] ?? '';

  GeminiATSService(); // Remove initialization logic from constructor

/*
  Future<GenerativeModel> _getWorkingModel() async {
    final key = _apiKey;
    if (key.isEmpty) throw Exception('Gemini API Key is missing.');

    // Try a preferred list of models
    final preferredModels = ['gemini-1.5-flash', 'gemini-1.5-pro', 'gemini-pro', 'gemini-1.0-pro'];
    
    // We create a temporary model to list available models
    // Note: listing models usually doesn't require a specific model instance, 
    // but the Dart SDK might need `GenerativeModel` to utilize the client. 
    // However, the SDK provides `GoogleGenerativeAI.listModels`.
    // Let's safe-check by trying the first one that works or listing them.
    
    // Simplest approach: Try defaults, if fail, just pick one.
    // Actually, relying on listModels requires the client.
    
    // Re-initialize with a 'safe' default first
    return GenerativeModel(
        model: 'gemini-1.5-flash', // Try the most common one first
        apiKey: key,
        generationConfig: GenerationConfig(
          temperature: 0.2,
          maxOutputTokens: 2000,
        ),
    );
  }
*/

  Future<Map<String, dynamic>> analyzeResume(String resumeText, String jobDescription) async {
    if (_apiKey.isEmpty) {
      throw Exception('Gemini API Key is missing. Please check your .env file.');
    }

    try {
      // 1. Configure the model
      // Using gemini-pro as it is widely supported and reliable for text generation
      _model = GenerativeModel(
        model: 'gemini-pro', 
        apiKey: _apiKey,
        generationConfig: GenerationConfig(temperature: 0.2, maxOutputTokens: 2000),
      );

      final prompt = _buildPrompt(resumeText, jobDescription);
      final response = await _model.generateContent([Content.text(prompt)]);
      
      final responseText = response.text;
      if (responseText == null || responseText.isEmpty) {
        throw Exception('Empty response from Gemini');
      }

      return _parseResponse(responseText);
    } catch (e) {
      _logger.e('Error analyzing resume with Gemini', error: e);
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
      // Clean up potential markdown code blocks
      String cleaned = responseText.replaceAll('```json', '').replaceAll('```', '').trim();
      return jsonDecode(cleaned);
    } catch (e) {
      _logger.e('Failed to parse Gemini response: $responseText', error: e);
      // Return a basic error result structure if parsing fails
      return {
        'atsScore': 0.0,
        'matchPercentage': 0.0,
        'missingKeywords': [],
        'suggestions': ['Error parsing AI response. Please try again.'],
        'feedback': 'Analysis failed.',
        'skillsFound': []
      };
    }
  }
}
