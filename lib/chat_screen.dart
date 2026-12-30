import 'dart:convert';
import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:file_picker/file_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; // ☁️ DATABASE
import 'package:firebase_auth/firebase_auth.dart'; // 🔐 AUTH
import 'app_background.dart';
import 'voice_service.dart';

class ChatScreen extends StatefulWidget {
  final String? initialPrompt;
  final bool autoStartListening;

  const ChatScreen({
    super.key,
    this.initialPrompt,
    this.autoStartListening = false,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  // --------------------------------------------------------
  // 🔑 API KEY (Provided via --dart-define-from-file=env.json)
  // --------------------------------------------------------
  static const String _apiKey = String.fromEnvironment('GEMINI_API_KEY');

  static const String _systemPrompt = '''
  You are a friendly Student Tutor. 
  1. Use Markdown formatting (bold, bullet points, code blocks) to make answers clear.
  2. Be encouraging and concise.
  ''';

  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<ChatMessage> _messages = [];
  bool _isLoading = false;

  final VoiceService _voiceService = VoiceService();
  bool _isListening = false;

  // 📂 FILE VARIABLES
  File? _selectedFile;
  String? _fileName;

  // 🗂️ SESSION VARIABLES
  String? _currentChatId; // ID of the current conversation
  List<Map<String, dynamic>> _chatHistoryList = []; // For the Sidebar

  @override
  void initState() {
    super.initState();
    _voiceService.initialize();

    // 1. Load the list of past chats for the sidebar
    _loadHistoryList();

    if (widget.initialPrompt != null) {
      Future.delayed(const Duration(milliseconds: 500), () {
        _sendMessage(widget.initialPrompt!);
      });
    }

    if (widget.autoStartListening) {
      Future.delayed(const Duration(milliseconds: 800), () {
        if (mounted) _toggleListening();
      });
    }
  }

  // --- 🗂️ HISTORY LIST LOGIC (SIDEBAR) ---

  // 1. Load list of conversations (Titles)
  Future<void> _loadHistoryList() async {
    User? user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    var snapshot = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('conversations')
        .orderBy('updatedAt', descending: true)
        .get();

    if (mounted) {
      setState(() {
        _chatHistoryList = snapshot.docs
            .map((doc) => {'id': doc.id, 'title': doc['title'] ?? 'New Chat'})
            .toList();
      });
    }
  }

  // 2. Load a specific conversation's messages
  Future<void> _loadSessionMessages(String chatId) async {
    User? user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    setState(() {
      _currentChatId = chatId;
      _messages.clear();
      _isLoading = true;
    });

    try {
      var snapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('conversations')
          .doc(chatId)
          .collection('messages')
          .orderBy('timestamp', descending: false)
          .get();

      if (mounted) {
        setState(() {
          for (var doc in snapshot.docs) {
            _messages.add(
              ChatMessage(text: doc['text'], isUser: doc['isUser']),
            );
          }
          _isLoading = false;
        });

        // Close the drawer if it's open
        if (Scaffold.of(context).isEndDrawerOpen) {
          Navigator.of(context).pop();
        }
        _scrollToBottom();
      }
    } catch (e) {
      print("Error loading session: $e");
      setState(() => _isLoading = false);
    }
  }

  // 3. Start a brand new empty chat
  void _startNewChat() {
    setState(() {
      _currentChatId = null;
      _messages.clear();
      _isLoading = false;
    });
    Navigator.of(context).pop(); // Close drawer
  }

  // --- 💾 SAVE TO DB (DEBUG VERSION) ---
  Future<void> _saveMessageToDb(String text, bool isUser) async {
    print("--- 🟢 STARTING SAVE ---");

    User? user = FirebaseAuth.instance.currentUser;

    // 1. CHECK LOGIN
    if (user == null) {
      print("❌ ERROR: User is NOT logged in. Cannot save.");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Error: You are not logged in!"),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    try {
      // 2. CHECK CONVERSATION ID (Create new if needed)
      if (_currentChatId == null) {
        print("ℹ️ Creating NEW conversation document...");
        String title = text.length > 30 ? "${text.substring(0, 30)}..." : text;

        DocumentReference sessionRef = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .collection('conversations')
            .add({
              'title': title,
              'createdAt': FieldValue.serverTimestamp(),
              'updatedAt': FieldValue.serverTimestamp(),
            });

        setState(() {
          _currentChatId = sessionRef.id;
        });
        print("✅ New Conversation Created! ID: $_currentChatId");
        // Refresh sidebar so the new chat appears instantly
        _loadHistoryList();
      } else {
        // Update the 'updatedAt' timestamp so it moves to top of list
        FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .collection('conversations')
            .doc(_currentChatId)
            .update({'updatedAt': FieldValue.serverTimestamp()});
        print("ℹ️ Saving to EXISTING conversation: $_currentChatId");
      }

      // 3. SAVE THE MESSAGE
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('conversations')
          .doc(_currentChatId)
          .collection('messages')
          .add({
            'text': text,
            'isUser': isUser,
            'timestamp': FieldValue.serverTimestamp(),
          });
      print("--- 🎉 SAVE SUCCESSFUL! ---");
    } catch (e) {
      print("❌ CRITICAL DATABASE ERROR: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Database Error: $e"),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // --- 🎙️ & 📂 STANDARD FUNCTIONS ---

  Future<void> _pickFile() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.any,
    );
    if (result != null) {
      setState(() {
        _selectedFile = File(result.files.single.path!);
        _fileName = result.files.single.name;
      });
    }
  }

  void _clearFile() {
    setState(() {
      _selectedFile = null;
      _fileName = null;
    });
  }

  void _toggleListening() async {
    if (_isListening) {
      await _voiceService.stop();
      setState(() => _isListening = false);
    } else {
      setState(() => _isListening = true);
      await _voiceService.startListening(
        onResult: (text) {
          setState(() {
            _textController.text = text;
            _textController.selection = TextSelection.fromPosition(
              TextPosition(offset: _textController.text.length),
            );
          });
        },
      );
    }
  }

  // --- 📨 SEND MESSAGE (HYBRID LOGIC) ---
  Future<void> _sendMessage(String text) async {
    if (text.trim().isEmpty && _selectedFile == null) return;

    // 1. Show User Message
    String displayText = text;
    if (_selectedFile != null) {
      displayText = "[Attached: $_fileName]\n$text";
    }

    setState(() {
      _messages.add(ChatMessage(text: displayText, isUser: true));
      _isLoading = true;
      _isListening = false;
    });

    // 💾 SAVE TO DB
    await _saveMessageToDb(displayText, true);

    _voiceService.stop();
    _textController.clear();

    // Capture file ref
    File? fileToSend = _selectedFile;
    _clearFile();
    _scrollToBottom();

    if (_apiKey.isEmpty) {
      if (mounted) {
        setState(() {
          _messages.add(
            ChatMessage(
              text:
                  "⚠️ Missing GEMINI_API_KEY. Put your key in env.json and run with --dart-define-from-file=env.json.",
              isUser: false,
            ),
          );
          _isLoading = false;
        });
      }
      _scrollToBottom();
      return;
    }

    // 🧠 SMART SWITCHING
    // Default: Gemma 3 (Unlimited, Text)
    // SIMULATED CR-02: Replace unsupported gemma-3-27b-it (text) and gemini-2.0-flash (attachments) with supported compatible Google Generative Language API models (see Issue #6).
    // Simulate Model Change
    String modelToUse = 'models/gemma-3-27b-it'; 
    // If File: Gemini 2.5 Flash (20 RPD, Images)
    if (fileToSend != null) {
      modelToUse = 'models/gemini-2.0-flash';
    }

    final cleanModelName = modelToUse.replaceFirst('models/', '');
    // Using v1beta for stability on both models
    final url = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/$cleanModelName:generateContent?key=$_apiKey',
    );

    // 2. Build Payload
    List<Map<String, dynamic>> apiPayload = [];

    // System Instruction
    apiPayload.add({
      "role": "user",
      "parts": [
        {"text": "SYSTEM INSTRUCTION: $_systemPrompt"},
      ],
    });
    apiPayload.add({
      "role": "model",
      "parts": [
        {"text": "Understood."},
      ],
    });

    // Chat History (Only current session messages)
    apiPayload.addAll(
      _messages.where((m) => m != _messages.last).map((msg) {
        return {
          "role": msg.isUser ? "user" : "model",
          "parts": [
            {"text": msg.text},
          ],
        };
      }).toList(),
    );

    // 3. Current Message Content
    List<Map<String, dynamic>> currentParts = [];
    if (text.trim().isNotEmpty) {
      currentParts.add({"text": text});
    }

    // Handle File
    if (fileToSend != null) {
      try {
        List<int> bytes = await fileToSend.readAsBytes();
        String base64File = base64Encode(bytes);
        String mimeType = "image/jpeg";
        if (_fileName!.toLowerCase().endsWith("pdf"))
          mimeType = "application/pdf";
        else if (_fileName!.toLowerCase().endsWith("png"))
          mimeType = "image/png";

        currentParts.add({
          "inline_data": {"mime_type": mimeType, "data": base64File},
        });
      } catch (e) {
        print("Error reading file: $e");
      }
    }

    apiPayload.add({"role": "user", "parts": currentParts});

    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({"contents": apiPayload}),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        try {
          final reply = data["candidates"][0]["content"]["parts"][0]["text"];
          if (mounted) {
            setState(() {
              _messages.add(ChatMessage(text: reply, isUser: false));
              _isLoading = false;
            });
            // 💾 SAVE AI REPLY
            _saveMessageToDb(reply, false);
          }
        } catch (e) {
          if (mounted)
            setState(() {
              _messages.add(
                ChatMessage(text: "Error parsing response.", isUser: false),
              );
              _isLoading = false;
            });
        }
      } else {
        String err = data['error']?['message'] ?? response.body;
        if (err.contains("quota")) {
          err = "Daily limit reached. Try text only.";
        }
        if (mounted)
          setState(() {
            _messages.add(ChatMessage(text: "⚠️ $err", isUser: false));
            _isLoading = false;
          });
      }
    } catch (e) {
      if (mounted)
        setState(() {
          _messages.add(
            ChatMessage(text: "Connection Error: $e", isUser: false),
          );
          _isLoading = false;
        });
    }
    _scrollToBottom();
  }
// Test Comment Date:30/12/2026 Author: Syukrone
  void _scrollToBottom() {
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

  @override
  Widget build(BuildContext context) {
    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,

        // --- 1. RIGHT SIDEBAR (DRAWER) ---
        endDrawer: Drawer(
          backgroundColor: const Color(0xFF1E1E1E),
          child: Column(
            children: [
              const SizedBox(height: 50),
              // NEW CHAT BUTTON
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: GestureDetector(
                  onTap: _startNewChat,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: Colors.blueAccent,
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add, color: Colors.white),
                        SizedBox(width: 8),
                        Text(
                          "New Chat",
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Divider(color: Colors.white24),
              const Padding(
                padding: EdgeInsets.only(left: 20, top: 10, bottom: 10),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    "History",
                    style: TextStyle(color: Colors.white54, fontSize: 14),
                  ),
                ),
              ),

              // LIST OF CHATS
              Expanded(
                child: _chatHistoryList.isEmpty
                    ? const Center(
                        child: Text(
                          "No history yet",
                          style: TextStyle(color: Colors.white24),
                        ),
                      )
                    : ListView.builder(
                        padding: EdgeInsets.zero,
                        itemCount: _chatHistoryList.length,
                        itemBuilder: (context, index) {
                          final chat = _chatHistoryList[index];
                          final bool isSelected = chat['id'] == _currentChatId;

                          return ListTile(
                            title: Text(
                              chat['title'],
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: isSelected
                                    ? Colors.white
                                    : Colors.white70,
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                              ),
                            ),
                            leading: Icon(
                              Icons.chat_bubble_outline,
                              color: isSelected
                                  ? Colors.cyanAccent
                                  : Colors.white54,
                              size: 20,
                            ),
                            tileColor: isSelected ? Colors.white10 : null,
                            onTap: () => _loadSessionMessages(chat['id']),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),

        // --- 2. HEADER (APP BAR) ---
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text(
            _currentChatId == null ? "New Conversation" : "Tutor AI",
            style: const TextStyle(color: Colors.white),
          ),
          centerTitle: true,
          // ⚠️ 3. ACTIONS: This puts the Clock Icon on the top right
          actions: [
            Builder(
              builder: (context) => IconButton(
                icon: const Icon(Icons.history, color: Colors.white, size: 28),
                onPressed: () => Scaffold.of(context).openEndDrawer(),
              ),
            ),
          ],
        ),

        body: Column(
          children: [
            Expanded(
              child: _messages.isEmpty && !_isLoading
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.auto_awesome,
                            size: 60,
                            color: Colors.white24,
                          ),
                          const SizedBox(height: 20),
                          const Text(
                            "Start a new chat",
                            style: TextStyle(color: Colors.white54),
                          ),
                          if (_selectedFile != null)
                            Text(
                              "File ready: $_fileName",
                              style: const TextStyle(color: Colors.cyanAccent),
                            ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 20,
                      ),
                      itemCount: _messages.length,
                      itemBuilder: (context, index) {
                        final msg = _messages[index];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 20),
                          child: Row(
                            mainAxisAlignment: msg.isUser
                                ? MainAxisAlignment.end
                                : MainAxisAlignment.start,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              if (!msg.isUser) ...[
                                const CircleAvatar(
                                  radius: 16,
                                  backgroundColor: Colors.transparent,
                                  child: Icon(
                                    Icons.auto_awesome,
                                    color: Colors.cyanAccent,
                                    size: 18,
                                  ),
                                ),
                                const SizedBox(width: 8),
                              ],
                              Flexible(
                                child: _GlassBubble(
                                  text: msg.text,
                                  isUser: msg.isUser,
                                ),
                              ),
                              if (msg.isUser) ...[
                                const SizedBox(width: 8),
                                const CircleAvatar(
                                  radius: 16,
                                  backgroundColor: Colors.transparent,
                                  child: Icon(
                                    Icons.person,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        );
                      },
                    ),
            ),

            if (_isLoading)
              const Padding(
                padding: EdgeInsets.only(bottom: 10),
                child: Center(
                  child: Text(
                    "Thinking...",
                    style: TextStyle(color: Colors.white70),
                  ),
                ),
              ),

            // --- 4. INPUT AREA ---
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: Column(
                  children: [
                    // FILE CHIP
                    if (_selectedFile != null)
                      Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white24,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.attach_file,
                              color: Colors.white,
                              size: 16,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                _fileName ?? "File",
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            GestureDetector(
                              onTap: _clearFile,
                              child: const Icon(
                                Icons.close,
                                color: Colors.white70,
                                size: 16,
                              ),
                            ),
                          ],
                        ),
                      ),

                    // INPUT BAR
                    ClipRRect(
                      borderRadius: BorderRadius.circular(30),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.4),
                            borderRadius: BorderRadius.circular(30),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.2),
                            ),
                          ),
                          child: Row(
                            children: [
                              // 📎 BUTTON
                              IconButton(
                                icon: const Icon(
                                  Icons.add_circle_outline,
                                  color: Colors.white70,
                                ),
                                onPressed: _pickFile,
                              ),

                              Expanded(
                                child: TextField(
                                  controller: _textController,
                                  style: const TextStyle(color: Colors.white),
                                  decoration: const InputDecoration(
                                    hintText: "Type or speak...",
                                    hintStyle: TextStyle(color: Colors.white54),
                                    border: InputBorder.none,
                                    contentPadding: EdgeInsets.symmetric(
                                      horizontal: 5,
                                    ),
                                  ),
                                  onSubmitted: _isLoading ? null : _sendMessage,
                                ),
                              ),

                              // 🎙️ MIC
                              GestureDetector(
                                onTap: _toggleListening,
                                child: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: _isListening
                                        ? Colors.redAccent.withOpacity(0.8)
                                        : Colors.transparent,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    _isListening ? Icons.mic_off : Icons.mic,
                                    color: Colors.white70,
                                    size: 22,
                                  ),
                                ),
                              ),

                              // SEND
                              Container(
                                decoration: const BoxDecoration(
                                  color: Colors.blueAccent,
                                  shape: BoxShape.circle,
                                ),
                                child: IconButton(
                                  icon: const Icon(
                                    Icons.arrow_upward,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                  onPressed: _isLoading
                                      ? null
                                      : () =>
                                            _sendMessage(_textController.text),
                                ),
                              ),
                            ],
                          ),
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
    );
  }
}

// 🎨 GLASS BUBBLE (Unchanged)
class _GlassBubble extends StatelessWidget {
  final String text;
  final bool isUser;

  const _GlassBubble({required this.text, required this.isUser});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.only(
        topLeft: const Radius.circular(20),
        topRight: const Radius.circular(20),
        bottomLeft: isUser
            ? const Radius.circular(20)
            : const Radius.circular(4),
        bottomRight: isUser
            ? const Radius.circular(4)
            : const Radius.circular(20),
      ),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: isUser
                ? const Color(0xFF4A90E2).withOpacity(0.6)
                : const Color(0xFF1E1E1E).withOpacity(0.7),
            border: Border.all(color: Colors.white.withOpacity(0.15), width: 1),
          ),
          child: MarkdownBody(
            data: text,
            selectable: true,
            styleSheet: MarkdownStyleSheet(
              p: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                height: 1.4,
              ),
              strong: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
              code: const TextStyle(
                color: Color(0xFF4CAF50),
                backgroundColor: Colors.transparent,
                fontFamily: 'monospace',
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ChatMessage {
  final String text;
  final bool isUser;
  ChatMessage({required this.text, required this.isUser});
}
