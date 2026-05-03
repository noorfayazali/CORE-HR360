import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:hr360/utils/logger.dart';

class VoiceInterviewService {
  final FlutterTts _flutterTts = FlutterTts();
  final stt.SpeechToText _speech = stt.SpeechToText();
  
  bool _isSpeaking = false;
  bool _isListening = false;
  bool _isInitialized = false;

  bool get isListening => _isListening;
  bool get isSpeaking => _isSpeaking;

  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      await _flutterTts.setLanguage('en-US');
      await _flutterTts.setPitch(1.0);
      await _flutterTts.setSpeechRate(0.5); // Slower for clarity
      
      _flutterTts.setStartHandler(() {
        _isSpeaking = true;
        Logger.info('TTS Started');
      });

      _flutterTts.setCompletionHandler(() {
        _isSpeaking = false;
        Logger.info('TTS Completed');
      });

      _flutterTts.setErrorHandler((msg) {
        _isSpeaking = false;
        Logger.error('TTS Error: $msg', Exception(msg));
      });
      
      // Initialize STT
      bool available = await _speech.initialize(
        onStatus: (status) => Logger.info('STT Status: $status'),
        onError: (errorNotification) {
          Logger.error('STT Error', Exception(errorNotification.errorMsg));
          _isListening = false;
        },
      );
      
      if (!available) {
        Logger.error('Speech recognition not available', Exception('STT Init Failed'));
      }
      
      _isInitialized = true;
      Logger.info('VoiceInterviewService Initialized');
    } catch (e) {
      Logger.error('Error initializing VoiceInterviewService', e);
    }
  }

  Future<void> speak(String text) async {
    if (text.isEmpty) return;
    try {
      // Stop listening if speaking starts to avoid feedback
      if (_isListening) await stopListening();
      
      await _flutterTts.speak(text);
    } catch (e) {
      Logger.error('Error in TTS speak', e);
    }
  }

  Future<void> stopSpeaking() async {
    await _flutterTts.stop();
    _isSpeaking = false;
  }

  Future<void> listen(
      {required Function(String) onResult, required Function(bool) onListeningStateChanged}) async {
    if (!_isInitialized) await initialize();
    
    // Stop speaking if listening starts
    if (_isSpeaking) await stopSpeaking();

    if (_isListening) {
      // Toggle off if already listening
      await stopListening();
      onListeningStateChanged(false);
      return;
    }

    try {
      bool available = await _speech.initialize();
      if (available) {
        _isListening = true;
        onListeningStateChanged(true);
        _speech.listen(
          onResult: (result) {
            if (result.finalResult) {
              onResult(result.recognizedWords);
              // Auto-stop after final result
              stopListening(); 
              onListeningStateChanged(false);
            } else {
               // Update UI with partial result if needed, but for now we wait for final
               // Or we can stream partials: onResult(result.recognizedWords);
            }
          },
          // listenMode: stt.ListenMode.dictation, // Deprecated
          pauseFor: const Duration(seconds: 3), // Wait 3s of silence before stopping
        );
      } else {
        Logger.error('STT not available', Exception('Permission denied or not supported'));
      }
    } catch (e) {
      Logger.error('Error in STT listen', e);
      _isListening = false;
      onListeningStateChanged(false);
    }
  }

  Future<void> stopListening() async {
    await _speech.stop();
    _isListening = false;
  }

  void dispose() {
    _flutterTts.stop();
    _speech.cancel();
  }
}
