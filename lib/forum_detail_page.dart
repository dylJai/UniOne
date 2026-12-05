import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'app_background.dart';
import 'glass_container.dart';

class ForumDetailPage extends StatefulWidget {
  final String forumId;
  final String title;
  final String category;

  const ForumDetailPage({
    super.key,
    required this.forumId,
    required this.title,
    required this.category,
  });

  @override
  State<ForumDetailPage> createState() => _ForumDetailPageState();
}

class _ForumDetailPageState extends State<ForumDetailPage> {
  final TextEditingController _commentController = TextEditingController();
  final User? user = FirebaseAuth.instance.currentUser;

  // --- DELETE POST LOGIC ---
  Future<void> _deletePost() async {
    bool confirm =
        await showDialog(
          context: context,
          builder: (context) => AlertDialog(
            backgroundColor: const Color(0xFF1A0033),
            title: const Text(
              "Delete Discussion?",
              style: TextStyle(color: Colors.white),
            ),
            content: const Text(
              "This will permanently remove this topic and all comments.",
              style: TextStyle(color: Colors.white70),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text("Cancel"),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text(
                  "Delete",
                  style: TextStyle(color: Colors.redAccent),
                ),
              ),
            ],
          ),
        ) ??
        false;

    if (confirm) {
      try {
        await FirebaseFirestore.instance
            .collection('forums')
            .doc(widget.forumId)
            .delete();
        if (mounted) Navigator.pop(context); // Go back to community list
      } catch (e) {
        debugPrint("Error deleting: $e");
      }
    }
  }

  // --- SEND COMMENT LOGIC ---
  Future<void> _sendComment() async {
    if (_commentController.text.trim().isEmpty) return;
    final String commentText = _commentController.text.trim();
    _commentController.clear();

    try {
      await FirebaseFirestore.instance
          .collection('forums')
          .doc(widget.forumId)
          .collection('comments')
          .add({
            'text': commentText,
            'authorName': user?.displayName ?? "Student",
            'authorId': user?.uid,
            'createdAt': FieldValue.serverTimestamp(),
          });
    } catch (e) {
      debugPrint("Error: $e");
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
          title: const Text(
            "Discussion",
            style: TextStyle(color: Colors.white, fontSize: 16),
          ),
          centerTitle: true,
          iconTheme: const IconThemeData(color: Colors.white),
        ),
        body: Column(
          children: [
            Expanded(
              child: StreamBuilder<DocumentSnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('forums')
                    .doc(widget.forumId)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData)
                    return const Center(
                      child: CircularProgressIndicator(color: Colors.white),
                    );

                  final forumData =
                      snapshot.data!.data() as Map<String, dynamic>?;
                  if (forumData == null)
                    return const Center(
                      child: Text(
                        "Topic no longer exists.",
                        style: TextStyle(color: Colors.white),
                      ),
                    );

                  String description = forumData['description'] ?? "";
                  String author = forumData['authorName'] ?? "Anonymous";
                  String category = forumData['category'] ?? widget.category;
                  String authorId = forumData['authorId'] ?? "";

                  return ListView(
                    padding: const EdgeInsets.all(24),
                    children: [
                      _buildMainPost(author, description, category, authorId),
                      const SizedBox(height: 30),
                      const Text(
                        "Comments",
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 15),
                      _buildCommentsStream(),
                    ],
                  );
                },
              ),
            ),
            _buildCommentInput(),
          ],
        ),
      ),
    );
  }

  Widget _buildMainPost(
    String author,
    String description,
    String category,
    String authorId,
  ) {
    // Determine if the current user is the author
    bool isMyPost = user?.uid == authorId;

    return GlassContainer(
      borderRadius: 20,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.blueAccent.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: Colors.blueAccent.withOpacity(0.5),
                    ),
                  ),
                  child: Text(
                    category.toUpperCase(),
                    style: const TextStyle(
                      color: Colors.blueAccent,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                // Show delete button only if user is the owner
                if (isMyPost)
                  IconButton(
                    onPressed: _deletePost,
                    icon: const Icon(
                      Icons.delete_outline,
                      color: Colors.redAccent,
                      size: 20,
                    ),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
              ],
            ),
            const SizedBox(height: 15),
            Text(
              widget.title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              description,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 15,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 25),
            Row(
              children: [
                const CircleAvatar(
                  radius: 18,
                  backgroundColor: Colors.white24,
                  child: Icon(Icons.person, color: Colors.white, size: 20),
                ),
                const SizedBox(width: 12),
                Text(
                  author,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCommentsStream() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('forums')
          .doc(widget.forumId)
          .collection('comments')
          .orderBy('createdAt', descending: false)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SizedBox();
        final docs = snapshot.data!.docs;
        return Column(
          children: docs.map((doc) {
            final data = doc.data() as Map<String, dynamic>;
            return _buildCommentItem(
              data['authorName'] ?? "Anonymous",
              data['text'] ?? "",
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildCommentItem(String author, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassContainer(
        borderRadius: 15,
        child: ListTile(
          leading: const CircleAvatar(
            radius: 14,
            backgroundColor: Colors.white10,
            child: Icon(Icons.person, size: 16, color: Colors.white),
          ),
          title: Text(
            author,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
          subtitle: Text(
            text,
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
        ),
      ),
    );
  }

  Widget _buildCommentInput() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 30),
      child: GlassContainer(
        borderRadius: 25,
        height: 55,
        child: Row(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: TextField(
                  controller: _commentController,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    hintText: "Write a comment...",
                    hintStyle: TextStyle(color: Colors.white54),
                    border: InputBorder.none,
                  ),
                ),
              ),
            ),
            IconButton(
              onPressed: _sendComment,
              icon: const Icon(Icons.send_rounded, color: Colors.blueAccent),
            ),
          ],
        ),
      ),
    );
  }
}
