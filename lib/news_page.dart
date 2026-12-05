import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'app_background.dart';
import 'glass_container.dart';
import 'news_detail_page.dart';
import 'admin_news_management_page.dart'; // Import the file where your Admin/Create logic lives

class NewsPage extends StatefulWidget {
  final bool isAdmin;
  const NewsPage({super.key, this.isAdmin = false});

  @override
  State<NewsPage> createState() => _NewsPageState();
}

class _NewsPageState extends State<NewsPage> {
  String _selectedTab = "News";

  @override
  Widget build(BuildContext context) {
    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,

        // --- ADD/MANAGE BUTTON (Visible only if isAdmin is true) ---
        floatingActionButton: widget.isAdmin
            ? FloatingActionButton(
                backgroundColor: Colors.blueAccent,
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    // This leads to your single management + create file
                    builder: (context) => const AdminNewsManagementPage(),
                  ),
                ),
                child: const Icon(Icons.settings_suggest, color: Colors.white),
              )
            : null,

        body: SafeArea(
          child: Column(
            children: [
              // --- HEADER ---
              _buildHeader(context),

              const SizedBox(height: 10),

              // --- TAB TOGGLE ---
              _buildTabToggle(),

              // --- LIVE LIST CONTENT ---
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('announcements')
                      .where('type', isEqualTo: _selectedTab)
                      .where(
                        'status',
                        isEqualTo: 'Published',
                      ) // Only show final posts
                      .orderBy('date', descending: true)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(20.0),
                          child: Text(
                            "Error: ${snapshot.error}\n\nTip: If you see an Index error in your console, click the link to enable this view.",
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.redAccent,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      );
                    }

                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(color: Colors.white),
                      );
                    }

                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      return _buildEmptyState();
                    }

                    return ListView.builder(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(24, 10, 24, 100),
                      itemCount: snapshot.data!.docs.length,
                      itemBuilder: (context, index) {
                        final doc = snapshot.data!.docs[index];
                        final data = doc.data() as Map<String, dynamic>;
                        return _buildNewsCard(data, doc.id);
                      },
                    );
                  },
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
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: const CircleAvatar(
              backgroundColor: Colors.white12,
              child: Icon(Icons.arrow_back, color: Colors.white),
            ),
          ),
          const Text(
            "Campus Feed",
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const CircleAvatar(
            backgroundColor: Colors.white10,
            backgroundImage: NetworkImage(
              "https://upload.wikimedia.org/wikipedia/en/thumb/2/25/Universiti_Malaysia_Sarawak_Logo.svg/1200px-Universiti_Malaysia_Sarawak_Logo.svg.png",
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabToggle() {
    return Container(
      height: 48,
      margin: const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
      decoration: BoxDecoration(
        color: Colors.white10,
        borderRadius: BorderRadius.circular(25),
      ),
      child: Row(children: [_buildTabItem("News"), _buildTabItem("Update")]),
    );
  }

  Widget _buildTabItem(String title) {
    bool isSelected = _selectedTab == title;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedTab = title),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          decoration: BoxDecoration(
            color: isSelected
                ? Colors.blueAccent.withOpacity(0.6)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(25),
          ),
          child: Center(
            child: Text(
              title,
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.white54,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.auto_stories_outlined,
            color: Colors.white24,
            size: 60,
          ),
          const SizedBox(height: 15),
          Text(
            "No published $_selectedTab found",
            style: const TextStyle(color: Colors.white54, fontSize: 16),
          ),
        ],
      ),
    );
  }

  Widget _buildNewsCard(Map<String, dynamic> data, String docId) {
    String formattedDate = "Recently";
    if (data['date'] != null) {
      DateTime dt = (data['date'] as Timestamp).toDate();
      formattedDate = DateFormat('MMM dd, yyyy').format(dt);
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: GestureDetector(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => NewsDetailPage(data: data, docId: docId),
          ),
        ),
        child: GlassContainer(
          borderRadius: 25,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Display Image if it exists
              if (data['imageUrl'] != null &&
                  data['imageUrl'].toString().isNotEmpty)
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(25),
                  ),
                  child: Image.network(
                    data['imageUrl'],
                    height: 160,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) =>
                        const SizedBox.shrink(),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          formattedDate,
                          style: const TextStyle(
                            color: Colors.blueAccent,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Icon(
                          Icons.arrow_forward_ios,
                          color: Colors.white24,
                          size: 14,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      data['title'] ?? "Untitled",
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      data['content'] ?? "Read more details...",
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                        height: 1.5,
                      ),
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
