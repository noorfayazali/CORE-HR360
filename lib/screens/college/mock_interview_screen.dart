import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hr360/services/college_placement_service.dart';
import 'package:hr360/services/voice_interview_service.dart';
import 'package:hr360/data/interview_questions.dart';
import 'package:hr360/services/gemini_interview_service.dart';
import 'package:provider/provider.dart';
import 'package:hr360/services/auth_service.dart';
import 'dart:ui'; // For ImageFilter

class MockInterviewScreen extends StatefulWidget {
  const MockInterviewScreen({super.key});

  @override
  State<MockInterviewScreen> createState() => _MockInterviewScreenState();
}

class _MockInterviewScreenState extends State<MockInterviewScreen> with TickerProviderStateMixin {
  final CollegePlacementService _service = CollegePlacementService();
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  
  late final VoiceInterviewService? _voiceService; 
  late final GeminiInterviewService? _geminiService; 
  
  late String _level;
  final List<Map<String, String>> _messages = []; 
  int _currentQuestionIndex = 0;
  double _totalScore = 0;
  bool _isFinished = false;
  bool _isProcessing = false;
  bool _isVoiceMode = false;
  bool _isListening = false;
  bool _hasSpokenWelcome = false;

  // Animation Controller for Mic Pulse
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  // Removed local _staticQuestions map in favor of shared data

  List<String> get questionsForRole {
    final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    final role = args?['role'] ?? 'Software Engineer';
    return InterviewQuestions.getQuestions(role, _level);
  }

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    );
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.2).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }
  
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    
    if (_messages.isNotEmpty) return;

    final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    _level = args?['level'] ?? 'L1';
    final role = args?['role'] ?? 'Software Engineer';
    
    _isVoiceMode = _level == 'L4';
    
    // Initialize Gemini
    _geminiService = GeminiInterviewService();
    _geminiService!.initialize(_level, jobRole: role).then((_) {
       // Start interview after Gemini is ready
       if (mounted && !_hasSpokenWelcome) {
          _startInterview();
       }
    });

    if (_isVoiceMode) {
      _voiceService = VoiceInterviewService();
      _voiceService!.initialize();
    } else {
      _voiceService = null;
    }
  }
  
  void _startInterview() async {
     _hasSpokenWelcome = true;
     String welcomeMsg = "Welcome to the Level $_level Mock Interview. Let's begin.";
     
     if (_geminiService != null) {
        // Trigger first dynamic question
        try {
           final firstQ = await _geminiService!.generateNextQuestion('I am ready to start the interview.');
           if (firstQ != null) {
              welcomeMsg += '\n\n$firstQ';
           } else {
              welcomeMsg += '\n\n${questionsForRole.first}';
           }
        } catch (e) {
           welcomeMsg += '\n\n${questionsForRole.first}';
        }
     } else {
        welcomeMsg += '\n\n${questionsForRole.first}';
     }

     _addMessage('ai', welcomeMsg);
     
     if (_isVoiceMode) {
       await _voiceService?.speak(welcomeMsg);
     }
  }

  void _addMessage(String role, String content) {
    if (!mounted) return;
    setState(() {
      _messages.add({'role': role, 'content': content});
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _handleSend() async {
    final text = _textController.text.trim();
    if (text.isEmpty) return;

    _textController.clear();
    _addMessage('user', text);
    
    _processAnswer(text);
  }
  
  Future<void> _processAnswer(String answer) async {
    setState(() => _isProcessing = true);

    await Future.delayed(const Duration(seconds: 1)); // UX delay
    
    // AI Grading & Next Question
    double score = answer.length > 50 ? 90 : (answer.length > 20 ? 60 : 30);
    _totalScore += score;
    
    _currentQuestionIndex++;
    
    // Limit dynamic interview to ~5 turns for this demo
    if (_currentQuestionIndex < 5) {
      String? nextQuestion;
      
      if (_geminiService != null) {
         nextQuestion = await _geminiService!.generateNextQuestion(answer);
      }
      
      // Fallback to static if Gemini failed (returned null) or service was null
      if (nextQuestion == null) {
         final questionsList = questionsForRole;
         
         // Only use static question if we haven't exhausted the list
         if (_currentQuestionIndex < questionsList.length) {
            nextQuestion = questionsList[_currentQuestionIndex];
         } else {
            // We ran out of static questions and Gemini is down. Force finish.
            _finishInterview();
            if (mounted) setState(() => _isProcessing = false);
            return;
         }
      }

      _addMessage('ai', nextQuestion);
      
      if (_isVoiceMode) {
        await _voiceService?.speak(nextQuestion);
      }
      
    } else {
      _finishInterview();
    }
    
    if (mounted) setState(() => _isProcessing = false);
  }

  Future<void> _finishInterview() async {
    final questionsList = questionsForRole;
    final finalScore = _totalScore / (questionsList.isEmpty ? 1 : questionsList.length);
    
    final completionMsg = 'Interview Complete. Calculating your results...';
    _addMessage('ai', completionMsg);
    
    final userId = Provider.of<AuthService>(context, listen: false).currentUser?.id;

    if (_isVoiceMode) {
        await _voiceService?.speak(completionMsg);
    }
    
    if (userId != null) {
      await _service.completeInterview(userId, _level, finalScore);
    }

    setState(() => _isFinished = true);
    
    if (mounted) {
       _showResultDialog(finalScore);
    }
  }
  
  Future<void> _toggleListening() async {
    if (_voiceService == null) return;
    
    if (_isListening) {
      await _voiceService!.stopListening();
      setState(() => _isListening = false);
      _pulseController.stop();
    } else {
      _pulseController.repeat(reverse: true);
      await _voiceService!.listen(
        onResult: (text) {
          if (mounted) {
             _textController.text = text;
             _handleSend(); 
          }
        }, 
        onListeningStateChanged: (state) {
          if (mounted) {
            setState(() => _isListening = state);
            if (!state) _pulseController.stop();
          }
        }
      );
    }
  }

  void _showResultDialog(double score) {
    final passed = score >= 70;
    
    // Modern Result Dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        elevation: 10,
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Colors.white, Colors.grey.shade50],
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: passed ? Colors.green.withValues(alpha: 0.1) : Colors.red.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  passed ? Icons.emoji_events : Icons.refresh,
                  size: 48,
                  color: passed ? Colors.green : Colors.red,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                passed ? 'Level Passed!' : 'Keep Practicing',
                style: GoogleFonts.poppins(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.black87),
              ),
              const SizedBox(height: 8),
              Text(
                'Your Score: ${score.toInt()}/100',
                style: GoogleFonts.poppins(fontSize: 18, color: Colors.indigo, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 16),
              Text(
                passed 
                ? 'Excellent work! You have unlocked the next level.' 
                : 'Review the feedback and retry to improve your score.',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(color: Colors.grey[600]),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                   onPressed: () {
                    Navigator.pop(ctx); 
                    Navigator.pop(context); 
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.indigo,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Back to Dashboard'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
  
  @override
  void dispose() {
    _voiceService?.dispose();
    _textController.dispose();
    _scrollController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(
          'Mock Interview - $_level',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w600, color: Colors.white),
        ), 
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        flexibleSpace: ClipRect(
          child: BackdropFilter(
             filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
             child: Container(color: Colors.black.withValues(alpha: 0.2)),
          ),
        ),
        actions: [
           if (_isVoiceMode)
             Padding(
               padding: const EdgeInsets.only(right: 16.0),
               child: _isListening 
                 ? const Icon(Icons.mic, color: Colors.redAccent) 
                 : const Icon(Icons.mic_none, color: Colors.white70),
             )
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
               const Color(0xFF1A237E), // Deep Indigo
               const Color(0xFF3949AB), // Indigo Overlay
               Colors.indigo.shade50,
            ],
            stops: const [0.0, 0.4, 1.0],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
               // Progress Indicator or Header info could go here
               Expanded(
                child: ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
                  itemCount: _messages.length + (_isProcessing ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == _messages.length) {
                       return Align(
                         alignment: Alignment.centerLeft,
                         child: Container(
                           margin: const EdgeInsets.only(left: 16, top: 8),
                           padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                           decoration: BoxDecoration(
                             color: Colors.white.withValues(alpha: 0.9),
                             borderRadius: BorderRadius.circular(20),
                           ),
                           child: Row(
                             mainAxisSize: MainAxisSize.min,
                             children: [
                               const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                               const SizedBox(width: 8),
                               Text('AI is thinking...', style: GoogleFonts.inter(fontSize: 12, color: Colors.grey[700])),
                             ],
                           ),
                         ),
                       );
                    }
                    final msg = _messages[index];
                    final isUser = msg['role'] == 'user';
                    return _buildChatBubble(msg['content']!, isUser);
                  },
                ),
              ),
              
              if (!_isFinished)
                _buildInputArea(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChatBubble(String message, bool isUser) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12.0),
      child: Row(
        mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isUser) ...[
            const CircleAvatar(
              backgroundColor: Colors.white,
              child: Icon(Icons.smart_toy, color: Colors.indigo),
            ),
            const SizedBox(width: 8),
          ],
          
          Flexible(
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: isUser 
                    ? const Color(0xFF5C6BC0) // Lighter indigo for user
                    : Colors.white.withValues(alpha: 0.95),
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(24),
                  topRight: const Radius.circular(24),
                  bottomLeft: isUser ? const Radius.circular(24) : Radius.zero,
                  bottomRight: isUser ? Radius.zero : const Radius.circular(24),
                ),
                boxShadow: [
                  BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 4))
                ],
              ),
              child: Text(
                message,
                style: GoogleFonts.inter(
                  fontSize: 15,
                  height: 1.5,
                  color: isUser ? Colors.white : Colors.black87,
                ),
              ),
            ),
          ),
          
          if (isUser) ...[
             const SizedBox(width: 8),
             const CircleAvatar(
               backgroundColor: Color(0xFF304FFE),
               child: Icon(Icons.person, color: Colors.white, size: 20),
             ),
          ],
        ],
      ),
    );
  }
  
  Widget _buildInputArea() {
    return ClipRRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.85),
            border: Border(top: BorderSide(color: Colors.white.withValues(alpha: 0.5))),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_isVoiceMode)
                 Padding(
                   padding: const EdgeInsets.only(bottom: 20.0),
                   child: ScaleTransition(
                     scale: _pulseAnimation,
                     child: GestureDetector(
                       onTap: _toggleListening,
                       child: Container(
                         height: 70,
                         width: 70,
                         decoration: BoxDecoration(
                           gradient: _isListening 
                              ? LinearGradient(colors: [Colors.redAccent, Colors.red.shade900])
                              : LinearGradient(colors: [Colors.indigoAccent, Colors.indigo.shade900]),
                           shape: BoxShape.circle,
                           boxShadow: [
                             BoxShadow(
                               color: _isListening ? Colors.redAccent.withValues(alpha: 0.4) : Colors.indigo.withValues(alpha: 0.4),
                               blurRadius: 15,
                               spreadRadius: 2,
                             )
                           ],
                         ),
                         child: Icon(
                           _isListening ? Icons.stop : Icons.mic,
                           color: Colors.white,
                           size: 32,
                         ),
                       ),
                     ),
                   ),
                 ),
                 
              Row(
                children: [
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(30),
                        boxShadow: [
                          BoxShadow(color: Colors.grey.withValues(alpha: 0.1), blurRadius: 4, offset: const Offset(0,2))
                        ],
                      ),
                      child: TextField(
                        controller: _textController,
                        style: GoogleFonts.inter(),
                        decoration: InputDecoration(
                          hintText: _isVoiceMode ? 'Listening...' : 'Type your answer...',
                          hintStyle: GoogleFonts.inter(color: Colors.grey[400]),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                        ),
                        minLines: 1,
                        maxLines: 4,
                        onSubmitted: (_) => _handleSend(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    decoration: const BoxDecoration(
                      color: Colors.indigo,
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.arrow_upward, color: Colors.white, size: 20),
                      onPressed: _handleSend,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
