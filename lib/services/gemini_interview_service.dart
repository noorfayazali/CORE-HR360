import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:hr360/utils/logger.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class GeminiInterviewService {
  late GenerativeModel _model;
  late ChatSession _chat;
  bool _isInitialized = false;

  // WARNING: In a real production app, this key should be in .env or passed securely.
  // For this project, we'll store it here or ask user. We'll use a placeholder for now.
  // The user will need to provide a valid key or we'll use a mocked fallback if key is invalid.
  // API Key loaded from secure .env file
  String get _apiKey => dotenv.env['GEMINI_API_KEY'] ?? '';

  Future<void> initialize(String level,
      {String jobRole = 'Software Engineer'}) async {
    if (_isInitialized) return;

    final key = _apiKey;
    if (key.isEmpty) {
      Logger.error('Gemini API Key is missing or empty in .env');
      return;
    }

    try {
      _model = GenerativeModel(
        model: 'gemini-2.0-flash-lite-001',
        apiKey: key,
        generationConfig: GenerationConfig(
          temperature: 0.9,
          maxOutputTokens: 150,
        ),
      );

      final String systemPrompt = _getPersonaPrompt(level, jobRole);

      // Initialize chat with system prompt context
      _chat = _model.startChat(history: [
        Content.text(systemPrompt),
        Content.model([
          TextPart(
              'Understood. I am ready to interview the candidate for the $jobRole position.')
        ]),
      ]);

      _isInitialized = true;
      Logger.info('GeminiInterviewService Initialized for $level ($jobRole)');
    } catch (e) {
      Logger.error('Error initializing Gemini', e);
    }
  }

  Future<String?> generateNextQuestion(String candidateResponse) async {
    if (!_isInitialized) {
      return null;
    }

    try {
      final response = await _chat.sendMessage(Content.text(candidateResponse));
      final text = response.text;
      if (text == null || text.isEmpty) {
        throw FormatException('Empty response from Gemini');
      }
      return text;
    } on FormatException catch (e) {
      Logger.error('Gemini API JSON Parse Error (likely empty body)', e);
      return null;
    } catch (e) {
      Logger.error('Gemini API Error', e);
      return null;
    }
  }

  Future<List<String>> generateInterviewQuestions(String jobRole,
      {int count = 5, String interviewType = 'AI-only Interview'}) async {
    try {
      final key = _apiKey;
      if (key.isEmpty) {
        throw Exception('API Key missing');
      }

      final model = GenerativeModel(
        model: 'gemini-2.0-flash-lite-001',
        apiKey: key,
      );

      final prompt = '''
      You are Sarah, an HR Manager. Generate $count interview questions for a "$jobRole" position.
      - Mix of role-specific technical questions (framed from an HR perspective) and behavioral questions.
      - Focus on past experience, cultural fit, and problem-solving.
      \${interviewType == 'HR + AI Interview' ? '- IMPORTANT: This is an "HR + AI Interview". You must prefix half the questions with "[HR]" and the other half with "[AI]" so that they take turns naturally asking questions. For example: "[HR] Tell me about..." and then "[AI] What is...".' : ''}
      - Return ONLY the questions, one per line.
      - No numbering or bullets (except the [HR] or [AI] prefix if applicable).
      ''';

      final response = await model.generateContent([Content.text(prompt)]);
      final text = response.text ?? '';

      // Parse lines
      final questions = text
          .split('\n')
          .map((l) => l.trim().replaceAll(
              RegExp(r'^[\d\-\.\s]+'), '')) // Remove bullets/numbers
          .where((l) => l.isNotEmpty)
          .take(count)
          .toList();

      if (questions.isEmpty) throw Exception('No questions generated');
      return questions;
    } catch (e) {
      Logger.error('Error generating question list', e);
      // Fallback
      return [
        'Tell me about yourself and your interest in the $jobRole role.',
        'Describe a challenging project you worked on.',
        'Where do you see yourself in 5 years?',
        'Why do you want to join our company?',
        'What are your salary expectations?'
      ];
    }
  }

  String _getPersonaPrompt(String level, String jobRole) {
    // Standard HR Persona for all levels
    String name = 'Sarah';
    String persona = 'professional and friendly HR Manager';
    String focus = '';

    if (level.contains('L1') || level.contains('Basic')) {
      focus = 'core competencies, cultural fit, and basic problem-solving skills';
    } else if (level.contains('L2') || level.contains('Intermediate')) {
      focus = 'past project experiences, teamwork, and practical application of skills';
    } else if (level.contains('L3') || level.contains('Advanced')) {
      focus = 'system constraints, scalability, and handling complex stakeholders';
    } else if (level.contains('L4') || level.contains('Expert')) {
      focus = 'leadership capabilities, strategic thinking, and conflict resolution';
    } else if (level.contains('L5') || level.contains('Executive')) {
      focus = 'executive vision, business strategy, and long-term organizational impact';
    } else {
      focus = 'general professional aptitude';
    }

    return '''
You are $name, a $persona.
You are conducting a $level mock interview for the role of **$jobRole**.
Your goal is to have a NATURAL conversation to assess the candidate's fit for this **$jobRole** position from an HR perspective, while also touching on necessary technical/role-specific traits.

RULES:
1.  **Persona**: Act like $name. Be $persona.
2.  **Flow**: Do NOT strictly follow a list. Listen to the candidate's answer.
    - If they mention a specific technology/skill, acknowledge it but focus on how they applied it.
    - If their answer is vague, gently probe for more details ("Could you give me a specific example of that?").
    - If the answer is great, acknowledge it warmly and pivot to a related topic.
3.  **One Question at a Time**: Never ask multiple questions in one go. Keep it conversational.
4.  **Focus**: Focus on $focus relative to **$jobRole**.
5.  **Spontaneity**: Feel free to throw in a situational question ("How would you handle...") if the conversation is going well.

start the interview now by introducing yourself and asking the first question.
''';
  }
}
