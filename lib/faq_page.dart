import 'dart:ui';
import 'package:flutter/material.dart';
import 'app_background.dart';
import 'glass_container.dart';
import 'chat_screen.dart';

class FaqPage extends StatelessWidget {
  const FaqPage({super.key});

  void _openChat(BuildContext context, String prompt) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ChatScreen(initialPrompt: prompt),
      ),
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
                      "FAQ",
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
                    children: [
                      const SizedBox(height: 20),
                      // ✅ FIXED: Text is now White
                      const Text(
                        "Hello, how can I\nhelp you?",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Colors.white, // <--- White
                        ),
                      ),
                      const SizedBox(height: 25),

                      // --- SEARCH BAR ---
                      GlassContainer(
                        borderRadius: 30,
                        height: 50,
                        width: double.infinity,
                        child: const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 16),
                          child: Row(
                            children: [
                              Icon(
                                Icons.search,
                                color: Colors.white70,
                              ), // <--- White Icon
                              SizedBox(width: 10),
                              Text(
                                "Search for answers",
                                style: TextStyle(
                                  color: Colors.white70,
                                ), // <--- White Text
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 30),

                      // --- GRID OF OPTIONS ---
                      GridView.count(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisCount: 2,
                        crossAxisSpacing: 15,
                        mainAxisSpacing: 15,
                        // ✅ FIXED: Increased ratio (1.3) makes boxes SHORTER (smaller)
                        childAspectRatio: 1.3,
                        children: [
                          _buildGridCard(
                            context,
                            icon: Icons.phone_in_talk_outlined,
                            label: "Contact lecturers\n& staff",
                            prompt: "How can I contact my lecturers?",
                          ),
                          _buildGridCard(
                            context,
                            icon: Icons.quiz_outlined,
                            label: "Generate a quiz\nfor a topic",
                            prompt:
                                "Can you generate a quiz for me on a specific topic?",
                          ),
                          _buildGridCard(
                            context,
                            icon: Icons.person_outline,
                            label: "Edit your user\nprofile",
                            prompt: "How do I edit my user profile?",
                          ),
                          _buildGridCard(
                            context,
                            icon: Icons.map_outlined,
                            label: "Campus\nLocation",
                            prompt: "Help me navigate the campus map.",
                          ),
                          _buildGridCard(
                            context,
                            icon: Icons.chat_bubble_outline,
                            label: "Interact with\npeers",
                            prompt:
                                "How can I interact with peers and lecturers?",
                          ),
                          _buildGridCard(
                            context,
                            icon: Icons.calendar_month_outlined,
                            label: "Create smart\ncalendar",
                            prompt:
                                "Help me create a smart calendar for my schedule.",
                          ),
                        ],
                      ),
                      const SizedBox(height: 40),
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

  Widget _buildGridCard(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String prompt,
  }) {
    return GestureDetector(
      onTap: () => _openChat(context, prompt),
      child: GlassContainer(
        borderRadius: 20,
        child: Padding(
          padding: const EdgeInsets.all(10.0), // Reduced padding slightly
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 30, color: Colors.white), // <--- White Icon
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.white, // <--- White Text
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
