import 'dart:convert';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_markdown/flutter_markdown.dart';
import 'app_background.dart';
import 'glass_container.dart';
import 'voice_service.dart';

class TalkWithAiScreen extends StatefulWidget {
  const TalkWithAiScreen({super.key});

  @override
  State<TalkWithAiScreen> createState() => _TalkWithAiScreenState();
}

class _TalkWithAiScreenState extends State<TalkWithAiScreen> {
  // --------------------------------------------------------
  // 🔑 API KEY (Provided via --dart-define-from-file=env.json)
  // --------------------------------------------------------
  static const String _apiKey = String.fromEnvironment('GEMINI_API_KEY');

  final VoiceService _voiceService = VoiceService();
  final ScrollController _scrollController = ScrollController();

  // State Variables
  String _userText =
      "Tap the mic to start conversation"; // Text showing what you said
  String _aiResponse = ""; // Text showing what AI said
  bool _isListening = false;
  bool _isThinking = false;

  // History for context (so AI remembers what you said previously)
  final List<Map<String, String>> _history = [];

  // SIMULATED CR-02: Replace unsupported gemma-3-27b-it voice prompt endpoint with a supported compatible model (see Issue #6).
  final String _modelEndpoint = 'models/gemma-3-27b-it';

  @override
  void initState() {
    super.initState();
    _voiceService.initialize();
  }

  // --- 🎙️ VOICE LOGIC ---
  void _toggleListening() async {
    if (_isListening) {
      // 🛑 STOP & SEND TO AI
      await _voiceService.stop();
      setState(() => _isListening = false);

      if (_userText != "Tap the mic to start conversation" &&
          _userText.isNotEmpty) {
        _fetchAiResponse(_userText);
      }
    } else {
      // 🎙️ START LISTENING
      setState(() {
        _isListening = true;
        _userText = "Listening...";
        _aiResponse = ""; // Clear previous answer while listening
      });

      await _voiceService.startListening(
        onResult: (text) {
          setState(() {
            _userText = text;
          });
        },
      );
    }
  }

  // --- 🧠 AI LOGIC (On the same page!) ---
  Future<void> _fetchAiResponse(String prompt) async {
    if (_apiKey.isEmpty) {
      setState(() {
        _aiResponse =
            "⚠️ Missing GEMINI_API_KEY. Put your key in env.json and run with --dart-define-from-file=env.json.";
        _isThinking = false;
      });
      return;
    }

    setState(() {
      _isThinking = true;
      // Save user message to history
      _history.add({"role": "user", "text": prompt});
    });

    final cleanModelName = _modelEndpoint.replaceFirst('models/', '');
    final url = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/$cleanModelName:generateContent?key=$_apiKey',
    );

    // Build the payload with history
    List<Map<String, dynamic>> apiPayload = [];

    // System Instruction Injection
    apiPayload.add({
      "role": "user",
      "parts": [
        {
          "text":
              "SYSTEM: You are a helpful voice assistant. Keep answers concise (2-3 sentences max) so they are easy to read quickly.",
        },
      ],
    });
    apiPayload.add({
      "role": "model",
      "parts": [
        {"text": "Understood."},
      ],
    });

    // Add conversation history
    apiPayload.addAll(
      _history.map((msg) {
        return {
          "role": msg["role"] == "user" ? "user" : "model",
          "parts": [
            {"text": msg["text"]},
          ],
        };
      }).toList(),
    );

    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({"contents": apiPayload}),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        final reply = data["candidates"][0]["content"]["parts"][0]["text"];
        setState(() {
          _aiResponse = reply;
          _isThinking = false;
          // Save AI response to history
          _history.add({"role": "model", "text": reply});
        });
      } else {
        setState(() {
          _aiResponse = "⚠️ Error: ${data['error']?['message']}";
          _isThinking = false;
        });
      }
    } catch (e) {
      setState(() {
        _aiResponse = "Connection Error. Please try again.";
        _isThinking = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
          title: const Text(
            "Voice Assistant",
            style: TextStyle(color: Colors.white),
          ),
          centerTitle: true,
        ),
        body: SafeArea(
          child: Column(
            children: [
              // --- 1. CONVERSATION AREA ---
              Expanded(
                child: SingleChildScrollView(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      const SizedBox(height: 20),

                      // 👤 USER BUBBLE (What you said)
                      Text(
                        _isListening ? "Listening..." : "You said:",
                        style: const TextStyle(
                          color: Colors.white54,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _userText,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 40),

                      // 🤖 AI BUBBLE (The Reply)
                      if (_isThinking)
                        const Column(
                          children: [
                            CircularProgressIndicator(color: Colors.cyanAccent),
                            SizedBox(height: 20),
                            Text(
                              "Thinking...",
                              style: TextStyle(color: Colors.cyanAccent),
                            ),
                          ],
                        )
                      else if (_aiResponse.isNotEmpty)
                        GlassContainer(
                          borderRadius: 20,
                          child: Padding(
                            padding: const EdgeInsets.all(20.0),
                            child: Column(
                              children: [
                                const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.auto_awesome,
                                      color: Colors.cyanAccent,
                                    ),
                                    SizedBox(width: 8),
                                    Text(
                                      "AI Answer",
                                      style: TextStyle(
                                        color: Colors.cyanAccent,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                MarkdownBody(
                                  data: _aiResponse,
                                  styleSheet: MarkdownStyleSheet(
                                    p: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      height: 1.5,
                                    ),
                                    strong: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),

              // --- 2. CONTROLS ---
              Padding(
                padding: const EdgeInsets.only(bottom: 40),
                child: Column(
                  children: [
                    // MIC BUTTON
                    GestureDetector(
                      onTap: _toggleListening,
                      child: Container(
                        height: 80,
                        width: 80,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _isListening
                              ? Colors.redAccent
                              : Colors.blueAccent,
                          border: Border.all(color: Colors.white, width: 3),
                          boxShadow: [
                            BoxShadow(
                              color:
                                  (_isListening
                                          ? Colors.redAccent
                                          : Colors.blueAccent)
                                      .withOpacity(0.5),
                              blurRadius: 20,
                              spreadRadius: 5,
                            ),
                          ],
                        ),
                        child: Icon(
                          _isListening ? Icons.stop : Icons.mic,
                          color: Colors.white,
                          size: 35,
                        ),
                      ),
                    ),
                    const SizedBox(height: 15),
                    Text(
                      _isListening ? "Tap to Stop" : "Tap to Speak",
                      style: const TextStyle(color: Colors.white54),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
