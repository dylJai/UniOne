import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'app_background.dart';
import 'glass_container.dart';

class CreateForumPage extends StatefulWidget {
  const CreateForumPage({super.key});

  @override
  State<CreateForumPage> createState() => _CreateForumPageState();
}

class _CreateForumPageState extends State<CreateForumPage> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descController = TextEditingController();
  String? selectedCategory;
  bool _isSaving = false;
  bool _isAnonymous = false;

  final List<String> categories = [
    'Academic',
    'Campus Life',
    'Faculty',
    'Study Groups',
    'Marketplace',
    'Lost & Found',
    'Conversation',
  ];

  // --- IMPROVED SAVE LOGIC ---
  Future<void> _handleCreateForum() async {
    final String title = _titleController.text.trim();
    if (title.isEmpty || selectedCategory == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please enter a title and select a category"),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    final User? user = FirebaseAuth.instance.currentUser;

    try {
      String finalAuthorName = "Anonymous Student";

      if (!_isAnonymous && user != null) {
        // 1. Try to get name from Firestore 'users' collection first (more reliable)
        DocumentSnapshot userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();

        if (userDoc.exists) {
          finalAuthorName =
              userDoc['fullName'] ?? user.displayName ?? "Student";
        } else {
          // 2. Fallback to Firebase Auth display name
          finalAuthorName = user.displayName ?? "Student";
        }
      }

      await FirebaseFirestore.instance.collection('forums').add({
        'title': title,
        'description': _descController.text.trim(),
        'category': selectedCategory,
        'authorId': user?.uid,
        'authorName': finalAuthorName, // Displays real name if not anonymous
        'isAnonymous': _isAnonymous,
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Failed to create forum: $e")));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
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
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
          title: const Text(
            "Create New Forum",
            style: TextStyle(color: Colors.white),
          ),
          centerTitle: true,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _label("Forum Title"),
              _buildTextField(_titleController, "Enter forum title..."),
              const SizedBox(height: 20),
              _label("Description (Optional)"),
              _buildTextField(
                _descController,
                "Enter description...",
                maxLines: 4,
              ),
              const SizedBox(height: 20),
              _label("Category"),
              _buildDropdown(),
              const SizedBox(height: 20),
              _buildAnonymousToggle(),
              const SizedBox(height: 30),
              _isSaving
                  ? const Center(
                      child: CircularProgressIndicator(color: Colors.white),
                    )
                  : _buildActionBtn(
                      "Create Forum",
                      Colors.deepPurpleAccent,
                      _handleCreateForum,
                    ),
              const SizedBox(height: 15),
              _buildActionBtn(
                "Cancel",
                Colors.white12,
                () => Navigator.pop(context),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- UI HELPER WIDGETS (Keep these the same) ---

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8, left: 4),
    child: Text(
      text,
      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
    ),
  );

  Widget _buildTextField(
    TextEditingController controller,
    String hint, {
    int maxLines = 1,
  }) {
    return GlassContainer(
      borderRadius: 15,
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: Colors.white54),
          contentPadding: const EdgeInsets.all(15),
          border: InputBorder.none,
        ),
      ),
    );
  }

  Widget _buildDropdown() {
    return GlassContainer(
      borderRadius: 15,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 15),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: selectedCategory,
            hint: const Text(
              "Select Category",
              style: TextStyle(color: Colors.white54),
            ),
            dropdownColor: const Color(0xFF1A0033),
            icon: const Icon(Icons.keyboard_arrow_down, color: Colors.white),
            isExpanded: true,
            items: categories.map((String value) {
              return DropdownMenuItem<String>(
                value: value,
                child: Text(value, style: const TextStyle(color: Colors.white)),
              );
            }).toList(),
            onChanged: (val) => setState(() => selectedCategory = val),
          ),
        ),
      ),
    );
  }

  Widget _buildAnonymousToggle() {
    return GlassContainer(
      borderRadius: 15,
      child: SwitchListTile(
        title: const Text(
          "Post Anonymously",
          style: TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
        subtitle: const Text(
          "Hide your name from other students",
          style: TextStyle(color: Colors.white54, fontSize: 11),
        ),
        value: _isAnonymous,
        activeColor: Colors.deepPurpleAccent,
        onChanged: (bool value) {
          setState(() {
            _isAnonymous = value;
          });
        },
      ),
    );
  }

  Widget _buildActionBtn(String title, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        height: 55,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(30),
        ),
        child: Center(
          child: Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }
}
