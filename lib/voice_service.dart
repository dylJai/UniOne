import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:permission_handler/permission_handler.dart';

class VoiceService {
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _isInitialized = false;

  // Initialize Speech Engine & Request Permissions
  Future<bool> initialize() async {
    // 1. Request Microphone Permission explicitly
    var status = await Permission.microphone.request();
    if (status != PermissionStatus.granted) {
      print('Mic permission denied');
      return false;
    }

    // 2. Initialize SpeechToText
    if (!_isInitialized) {
      _isInitialized = await _speech.initialize(
        onStatus: (status) => print('Voice Status: $status'),
        onError: (error) => print('Voice Error: $error'),
      );
    }
    return _isInitialized;
  }

  // Start Listening
  // onResult: A function that updates the text UI as you speak
  Future<void> startListening({required Function(String) onResult}) async {
    if (!_isInitialized) {
      bool success = await initialize();
      if (!success) return;
    }

    await _speech.listen(
      onResult: (val) => onResult(val.recognizedWords),
      listenFor: const Duration(seconds: 30),
      pauseFor: const Duration(seconds: 5),
      cancelOnError: true,
    );
  }

  // Stop Listening
  Future<void> stop() async {
    await _speech.stop();
  }

  // Check if actively listening
  bool get isListening => _speech.isListening;
}
