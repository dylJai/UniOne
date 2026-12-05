import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'app_background.dart';
import 'glass_container.dart';
import 'chat_screen.dart'; // Standard Text Chat
import 'talk_with_ai_screen.dart'; // 🎤 New Voice Mode
import 'faq_page.dart'; // ❓ New FAQ Grid Page

class AiAssistancePage extends StatefulWidget {
  const AiAssistancePage({super.key});

  @override
  State<AiAssistancePage> createState() => _AiAssistancePageState();
}

class _AiAssistancePageState extends State<AiAssistancePage> {
  String userName = "Student";

  @override
  void initState() {
    super.initState();
    _fetchUserName();
  }

  Future<void> _fetchUserName() async {
    User? user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        var doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();
        if (doc.exists && mounted) {
          setState(() {
            String fullName = doc.data()?['fullName'] ?? "Student";
            userName = fullName.split(" ")[0];
          });
        }
      } catch (e) {
        print("Error fetching user: $e");
      }
    }
  }

  // 1. Open Standard Text Chat
  void _openTextChat([String? prompt]) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ChatScreen(initialPrompt: prompt),
      ),
    );
  }

  // 2. Open Voice Mode
  void _openVoiceMode() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const TalkWithAiScreen()),
    );
  }

  // 3. Open FAQ Grid
  void _openFaqPage() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const FaqPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Column(
            children: [
              // --- HEADER ---
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 10,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    CircleAvatar(
                      backgroundColor: Colors.white24,
                      child: IconButton(
                        icon: const Icon(Icons.arrow_back, color: Colors.white),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ),
                    const Text(
                      "AI Assistance",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const CircleAvatar(
                      backgroundColor: Colors.transparent,
                      backgroundImage: NetworkImage(
                        "https://upload.wikimedia.org/wikipedia/en/thumb/2/25/Universiti_Malaysia_Sarawak_Logo.svg/1200px-Universiti_Malaysia_Sarawak_Logo.svg.png",
                      ),
                      radius: 20,
                    ),
                  ],
                ),
              ),

              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 20),
                      Text(
                        "Hey $userName",
                        style: const TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const Text(
                        "Let's see what I can do for you",
                        style: TextStyle(fontSize: 16, color: Colors.white70),
                      ),
                      const SizedBox(height: 30),

                      // --- MAIN ACTION GRID ---
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // BIG "ASK ME" CARD (Let's Talk)
                          Expanded(
                            flex: 5,
                            child: GlassContainer(
                              borderRadius: 20,
                              height: 220,
                              child: Padding(
                                padding: const EdgeInsets.all(16.0),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    ShaderMask(
                                      shaderCallback: (bounds) =>
                                          const LinearGradient(
                                            colors: [
                                              Colors.blue,
                                              Colors.cyanAccent,
                                            ],
                                            begin: Alignment.topLeft,
                                            end: Alignment.bottomRight,
                                          ).createShader(bounds),
                                      child: const Icon(
                                        Icons.auto_awesome,
                                        size: 60,
                                        color: Colors.white,
                                      ),
                                    ),
                                    const SizedBox(height: 15),
                                    const Text(
                                      "Ask me anything!",
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                    const SizedBox(height: 15),
                                    Container(
                                      height: 40,
                                      width: double.infinity,
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                          colors: [
                                            Colors.white30,
                                            Colors.white10,
                                          ],
                                        ),
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(
                                          color: Colors.white30,
                                        ),
                                      ),
                                      child: TextButton(
                                        // 🎤 PRESSING THIS OPENS VOICE UI
                                        onPressed: _openVoiceMode,
                                        child: const Text(
                                          "Let's talk",
                                          style: TextStyle(color: Colors.white),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 15),

                          // RIGHT COLUMN (Chat & FAQ)
                          Expanded(
                            flex: 4,
                            child: Column(
                              children: [
                                _buildSquareBtn(
                                  icon: Icons.keyboard_command_key,
                                  label: "Chat with AI",
                                  // 💬 PRESSING THIS OPENS TEXT MODE
                                  onTap: () => _openTextChat(),
                                ),
                                const SizedBox(height: 15),
                                _buildSquareBtn(
                                  icon: Icons.help_outline,
                                  label: "FAQ",
                                  // ❓ PRESSING THIS OPENS FAQ GRID
                                  onTap: _openFaqPage,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 30),

                      // --- SUGGESTIONS ---
                      const Text(
                        "AI Suggestions",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 15),

                      _buildSuggestionBtn(
                        "View timetable",
                        onTap: () =>
                            _openTextChat("How do I view my timetable?"),
                      ),
                      _buildSuggestionBtn(
                        "Edit user profile",
                        onTap: () =>
                            _openTextChat("How can I edit my user profile?"),
                      ),
                      _buildSuggestionBtn(
                        "View Productive Tools",
                        onTap: () => _openTextChat(
                          "What productive tools are available?",
                        ),
                      ),
                      _buildSuggestionBtn(
                        "Contact lecturers",
                        onTap: () => _openTextChat(
                          "Help me find contact info for lecturers.",
                        ),
                      ),

                      const SizedBox(height: 100), // Space for bottom nav
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),

        // --- BOTTOM NAV ---
        bottomNavigationBar: Padding(
          padding: const EdgeInsets.only(bottom: 20, left: 24, right: 24),
          child: GlassContainer(
            borderRadius: 30,
            height: 70,
            width: double.infinity,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                IconButton(
                  icon: const Icon(
                    Icons.home_filled,
                    color: Colors.white54,
                    size: 28,
                  ),
                  onPressed: () => Navigator.pop(context),
                ),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white24,
                  ),
                  child: const Icon(
                    Icons.keyboard_command_key,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
                const Icon(
                  Icons.person_outline,
                  color: Colors.white54,
                  size: 28,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // --- HELPER WIDGETS ---

  Widget _buildSquareBtn({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: GlassContainer(
        borderRadius: 20,
        height: 100,
        width: double.infinity,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 30, color: Colors.white),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSuggestionBtn(String label, {required VoidCallback onTap}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: GestureDetector(
        onTap: onTap,
        child: GlassContainer(
          borderRadius: 30,
          height: 55,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
