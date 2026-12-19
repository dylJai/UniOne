import 'dart:convert'; // Needed for Base64
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'glass_container.dart';
import 'app_background.dart';
import 'achievements_screen.dart';

class UserProfileScreen extends StatefulWidget {
  final VoidCallback? onBack;

  const UserProfileScreen({super.key, this.onBack});

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  final User? user = FirebaseAuth.instance.currentUser;
  bool _isUploading = false;

  // --- BASE64 IMAGE LOGIC (No Storage Bucket Needed) ---
  Future<void> _pickAndSaveImage() async {
    if (user == null) return;

    final ImagePicker picker = ImagePicker();

    // 1. Pick Image
    final XFile? image = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 512, // Resize to keep string small
      maxHeight: 512,
      imageQuality: 50, // Compress to save database space
    );

    if (image == null) return;

    setState(() => _isUploading = true);

    try {
      // 2. Convert Image File to Base64 String
      final bytes = await File(image.path).readAsBytes();
      final String base64Image = base64Encode(bytes);

      // 3. Save String directly to Firestore
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user!.uid)
          .update({'photoBase64': base64Image});

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile picture updated!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Column(
            children: [
              _buildHeader(context),
              Expanded(
                child: SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 20),
                        _buildUserInfoCard(),
                        const SizedBox(height: 20),
                        _buildStatsGrid(context),
                        const SizedBox(height: 20),
                        _buildSectionTitle("Recent Achievements"),
                        _buildRecentAchievements(),
                        const SizedBox(height: 20),
                        _buildSectionTitle("Recent Certificates"),
                        _buildRecentCertificates(),
                        const SizedBox(height: 100),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        children: [
          GestureDetector(
            onTap: () {
              if (widget.onBack != null) {
                widget.onBack!();
              } else {
                Navigator.of(context).maybePop();
              }
            },
            child: Container(
              width: 45,
              height: 45,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.15),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white30),
              ),
              child: const Icon(Icons.arrow_back, color: Colors.white),
            ),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text(
                  'User Profile',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '& Portfolio',
                  style: TextStyle(color: Colors.white70, fontSize: 14),
                ),
              ],
            ),
          ),
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white30),
            ),
            child: const Icon(Icons.school, color: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _buildUserInfoCard() {
    if (user == null) {
      return const Center(
        child: Text(
          "Please login to view profile",
          style: TextStyle(color: Colors.white),
        ),
      );
    }

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(user!.uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: Colors.white),
          );
        }
        if (!snapshot.hasData || !snapshot.data!.exists) {
          return const Text(
            "User data not found",
            style: TextStyle(color: Colors.white),
          );
        }

        final data = snapshot.data!.data() as Map<String, dynamic>;
        final String fullName = data['fullName'] ?? "U";
        // Check for Base64 string first, then fallback to URL (backward compatibility)
        final String? photoBase64 = data['photoBase64'];
        final String? photoUrl = data['photoUrl'];

        return GlassContainer(
          borderRadius: 20,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                // --- CLICKABLE PROFILE AVATAR ---
                GestureDetector(
                  onTap: _isUploading ? null : _pickAndSaveImage,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CircleAvatar(
                        radius: 35,
                        backgroundColor: Colors.white.withOpacity(0.2),
                        // LOGIC: Use Base64 Memory Image if available, else Network, else Initials
                        backgroundImage: photoBase64 != null
                            ? MemoryImage(base64Decode(photoBase64))
                            : (photoUrl != null
                                  ? NetworkImage(photoUrl) as ImageProvider
                                  : null),
                        child: (photoBase64 == null && photoUrl == null)
                            ? Text(
                                fullName[0].toUpperCase(),
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              )
                            : null,
                      ),

                      if (_isUploading)
                        const SizedBox(
                          width: 70,
                          height: 70,
                          child: CircularProgressIndicator(
                            color: Colors.blueAccent,
                            strokeWidth: 3,
                          ),
                        ),

                      if (!_isUploading)
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: const BoxDecoration(
                              color: Colors.blueAccent,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.camera_alt,
                              size: 14,
                              color: Colors.white,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 20),

                // Details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildInfoRow('Name:', fullName),
                      const SizedBox(height: 8),
                      _buildInfoRow('Matric:', data['matricNumber'] ?? "N/A"),
                      const SizedBox(height: 8),
                      _buildInfoRow('Email:', user!.email ?? "No Email"),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 60,
          child: Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatsGrid(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: user != null
          ? FirebaseFirestore.instance
                .collection('users')
                .doc(user!.uid)
                .collection('achievements')
                .snapshots()
          : const Stream.empty(),
      builder: (context, snapshot) {
        final count = snapshot.hasData ? snapshot.data!.docs.length : 0;
        return GlassContainer(
          borderRadius: 20,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: IntrinsicHeight(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: const [
                            Icon(
                              Icons.emoji_events,
                              color: Colors.amber,
                              size: 20,
                            ),
                            SizedBox(width: 8),
                            Text(
                              "Awards",
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        Text(
                          "$count",
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Text(
                          "Total Earned",
                          style: TextStyle(color: Colors.white38, fontSize: 10),
                        ),
                      ],
                    ),
                  ),
                  Container(width: 1, color: Colors.white24),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: const [
                            Icon(
                              Icons.trending_up,
                              color: Colors.greenAccent,
                              size: 20,
                            ),
                            SizedBox(width: 8),
                            Text(
                              "Progress",
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        const Text(
                          "80%",
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Text(
                          // SIMULATED CR-01: Course Completion should read real course data (see issue #1).
                          "Course Completion",
                          style: TextStyle(color: Colors.white38, fontSize: 10),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, left: 5),
      child: Text(
        title,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildRecentAchievements() {
    return GlassContainer(
      borderRadius: 20,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            StreamBuilder<QuerySnapshot>(
              stream: user != null
                  ? FirebaseFirestore.instance
                        .collection('users')
                        .doc(user!.uid)
                        .collection('achievements')
                        .orderBy('createdAt', descending: true)
                        .snapshots()
                  : const Stream.empty(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const SizedBox();
                final awards = snapshot.data!.docs
                    .map((doc) => doc.data() as Map<String, dynamic>)
                    .where((data) => (data['type'] ?? 'Award') == 'Award')
                    .take(2)
                    .toList();
                if (awards.isEmpty)
                  return const Padding(
                    padding: EdgeInsets.only(bottom: 10),
                    child: Text(
                      "No awards added yet.",
                      style: TextStyle(color: Colors.white54),
                    ),
                  );
                return Column(
                  children: awards
                      .map(
                        (data) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _buildBulletItem(data['title'] ?? "Untitled"),
                        ),
                      )
                      .toList(),
                );
              },
            ),
            const SizedBox(height: 5),
            _buildViewAllLink(),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentCertificates() {
    return GlassContainer(
      borderRadius: 20,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            StreamBuilder<QuerySnapshot>(
              stream: user != null
                  ? FirebaseFirestore.instance
                        .collection('users')
                        .doc(user!.uid)
                        .collection('achievements')
                        .orderBy('createdAt', descending: true)
                        .snapshots()
                  : const Stream.empty(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const SizedBox();
                final certs = snapshot.data!.docs
                    .map((doc) => doc.data() as Map<String, dynamic>)
                    .where((data) => data['type'] == 'Certificate')
                    .take(2)
                    .toList();
                if (certs.isEmpty)
                  return const Padding(
                    padding: EdgeInsets.only(bottom: 10),
                    child: Text(
                      "No certificates added yet.",
                      style: TextStyle(color: Colors.white54),
                    ),
                  );
                return Column(
                  children: certs
                      .map(
                        (data) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _buildBulletItem(
                            data['title'] ?? "Untitled Certificate",
                          ),
                        ),
                      )
                      .toList(),
                );
              },
            ),
            const SizedBox(height: 5),
            _buildViewAllLink(),
          ],
        ),
      ),
    );
  }

  Widget _buildViewAllLink() {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const AchievementsScreen()),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: const [
          Text(
            "View All",
            style: TextStyle(
              color: Colors.blueAccent,
              fontWeight: FontWeight.bold,
            ),
          ),
          Icon(Icons.arrow_forward_ios, size: 12, color: Colors.blueAccent),
        ],
      ),
    );
  }

  Widget _buildBulletItem(String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "• ",
          style: TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(color: Colors.white70, fontSize: 14),
          ),
        ),
      ],
    );
  }
}
