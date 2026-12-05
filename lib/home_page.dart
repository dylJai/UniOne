import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'app_background.dart';
import 'glass_container.dart';
import 'ai_assistance_page.dart';
import 'dashboard_screen.dart';
import 'academic_management_screen.dart';
import 'user_profile_screen.dart';
import 'community_page.dart';
import 'news_page.dart';
import 'admin_news_management_page.dart'; // <--- Link to staff management

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  User? currentUser = FirebaseAuth.instance.currentUser;
  Map<String, dynamic>? userData;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchUserData();
  }

  Future<void> _fetchUserData() async {
    if (currentUser != null) {
      try {
        DocumentSnapshot doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(currentUser!.uid)
            .get();

        if (doc.exists && mounted) {
          setState(() {
            userData = doc.data() as Map<String, dynamic>;
            _isLoading = false;
          });
        }
      } catch (e) {
        if (mounted) setState(() => _isLoading = false);
      }
    }
  }

  // --- LOGOUT DIALOG FUNCTION ---
  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text("Logout", style: TextStyle(color: Colors.white)),
        content: const Text(
          "Are you sure you want to sign out?",
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              "Cancel",
              style: TextStyle(color: Colors.white38),
            ),
          ),
          TextButton(
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              if (mounted) {
                // Navigates to login and removes all previous screens from the stack
                Navigator.of(
                  context,
                ).pushNamedAndRemoveUntil('/login', (route) => false);
              }
            },
            child: const Text(
              "Logout",
              style: TextStyle(
                color: Colors.redAccent,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: _isLoading
            ? const Center(
                child: CircularProgressIndicator(color: Colors.white),
              )
            : SafeArea(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildHeader(),
                      const SizedBox(height: 25),

                      // --- STAFF CONTROL PANEL (Visible only to Staff) ---
                      if (userData?['role'] == 'Staff') ...[
                        _buildStaffAdminPanel(),
                        const SizedBox(height: 15),
                      ],

                      _buildProfileSection(),
                      const SizedBox(height: 15),

                      Row(
                        children: [
                          Expanded(child: _buildAiAssistanceCard()),
                          const SizedBox(width: 15),
                          Expanded(child: _buildCampusNewsCard()),
                        ],
                      ),
                      const SizedBox(height: 15),

                      _buildCommunitySection(),
                      const SizedBox(height: 15),

                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: _buildProductivitySection()),
                          const SizedBox(width: 15),
                          Expanded(child: _buildAcademicSection()),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  // --- STAFF ONLY: CONTROL PANEL LINKED TO MANAGEMENT ---
  Widget _buildStaffAdminPanel() {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => const AdminNewsManagementPage(),
        ),
      ),
      child: GlassContainer(
        borderRadius: 25,
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.blueAccent.withOpacity(0.2), Colors.transparent],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(25),
          ),
          child: const ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(
              backgroundColor: Colors.blueAccent,
              child: Icon(Icons.campaign, color: Colors.white),
            ),
            title: Text(
              "Staff Control Panel",
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            subtitle: Text(
              "Manage campus news & updates",
              style: TextStyle(color: Colors.white70, fontSize: 11),
            ),
            trailing: Icon(
              Icons.settings_suggest_outlined,
              color: Colors.white,
              size: 28,
            ),
          ),
        ),
      ),
    );
  }

  // --- HEADER: GREETING, PROFILE PIC & LOGOUT ---
  Widget _buildHeader() {
    String fullName = userData?['fullName'] ?? "User";
    String firstName = fullName.split(" ")[0];
    String? photoBase64 = userData?['photoBase64'];
    String? photoUrl = userData?['photoUrl'];
    ImageProvider? backgroundImage;

    if (photoBase64 != null && photoBase64.isNotEmpty) {
      try {
        backgroundImage = MemoryImage(base64Decode(photoBase64));
      } catch (e) {
        debugPrint("Image error: $e");
      }
    } else if (photoUrl != null && photoUrl.isNotEmpty) {
      backgroundImage = NetworkImage(photoUrl);
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Welcome back,",
              style: TextStyle(fontSize: 24, color: Colors.white70),
            ),
            Text(
              "$firstName!",
              style: const TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ],
        ),
        Row(
          children: [
            GestureDetector(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                      UserProfileScreen(onBack: () => Navigator.pop(context)),
                ),
              ),
              child: Container(
                height: 60,
                width: 60,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white24, width: 2),
                  image: backgroundImage != null
                      ? DecorationImage(
                          image: backgroundImage,
                          fit: BoxFit.cover,
                        )
                      : null,
                ),
                child: backgroundImage == null
                    ? const Center(
                        child: Icon(
                          Icons.person,
                          color: Colors.white,
                          size: 30,
                        ),
                      )
                    : null,
              ),
            ),
            const SizedBox(width: 12),
            // --- LOGOUT BUTTON ADDED HERE ---
            GestureDetector(
              onTap: _showLogoutDialog,
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: const BoxDecoration(
                  color: Colors.white12,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.logout_rounded,
                  color: Colors.redAccent,
                  size: 22,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // --- PROFILE SECTION ---
  Widget _buildProfileSection() {
    bool isStaff = userData?['role'] == 'Staff';
    return GlassContainer(
      borderRadius: 25,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              isStaff
                  ? "Staff Profile\n& ID Card"
                  : "User Profile\n& Portfolio",
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white12,
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: Colors.white24),
              ),
              child: Row(
                children: [
                  Icon(
                    isStaff ? Icons.work_outline : Icons.badge,
                    color: Colors.white,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    isStaff
                        ? (userData?['staffId'] ?? "N/A")
                        : (userData?['matricNumber'] ?? "N/A"),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- BENTO BOX TILES ---
  Widget _buildAiAssistanceCard() {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const AiAssistancePage()),
      ),
      child: GlassContainer(
        borderRadius: 25,
        height: 160,
        child: const Padding(
          padding: EdgeInsets.all(15.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "AI Assistance",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              Spacer(),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.chat_bubble_outline,
                    size: 35,
                    color: Colors.white70,
                  ),
                  SizedBox(width: 5),
                  Icon(Icons.smart_toy, size: 45, color: Colors.yellowAccent),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCampusNewsCard() {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const NewsPage()),
      ),
      child: GlassContainer(
        borderRadius: 25,
        height: 160,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.all(15.0),
              child: Text(
                "Campus News\n& Update",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.all(12.0),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white10,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('announcements')
                      .where('status', isEqualTo: 'Published')
                      .limit(1)
                      .snapshots(),
                  builder: (context, snapshot) {
                    bool hasNews =
                        snapshot.hasData && snapshot.data!.docs.isNotEmpty;
                    return Row(
                      children: [
                        const Icon(
                          Icons.notification_important,
                          size: 18,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            hasNews
                                ? "One update available!"
                                : "No new updates",
                            style: const TextStyle(
                              fontSize: 9,
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCommunitySection() {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const CommunityPage()),
      ),
      child: GlassContainer(
        borderRadius: 25,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const Text(
                "Communication & Community",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 15),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 15,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: Colors.white10,
                  borderRadius: BorderRadius.circular(40),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.forum_outlined, color: Colors.white70),
                    const SizedBox(width: 15),
                    Expanded(
                      child: Text(
                        "Join student discussions",
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.white70,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.arrow_forward_ios,
                      size: 14,
                      color: Colors.white54,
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

  Widget _buildProductivitySection() {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const DashboardScreen()),
      ),
      child: GlassContainer(
        borderRadius: 25,
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Column(
            children: [
              const Text(
                "Productivity",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 15),
              _innerItem(Icons.event_note, "Calendar"),
              _innerItem(Icons.edit_calendar, "Tasks"),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAcademicSection() {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => const AcademicManagementScreen(),
        ),
      ),
      child: GlassContainer(
        borderRadius: 25,
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Column(
            children: [
              const Text(
                "Academic",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 15),
              _innerItem(Icons.emoji_events_outlined, "CGPA"),
              _innerItem(Icons.auto_stories, "Notes"),
            ],
          ),
        ),
      ),
    );
  }

  Widget _innerItem(IconData icon, String text) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white10,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: Colors.white70),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 9,
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
