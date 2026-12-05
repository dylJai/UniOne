import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'app_background.dart';
import 'glass_container.dart';

class NewsDetailPage extends StatelessWidget {
  final Map<String, dynamic> data;
  final String docId;

  const NewsDetailPage({super.key, required this.data, required this.docId});

  @override
  Widget build(BuildContext context) {
    // Format timestamp reliably
    String formattedDate = "Unknown Date";
    if (data['date'] != null) {
      final dynamic dateVal = data['date'];
      if (dateVal is Timestamp) {
        formattedDate = DateFormat('dd MMMM yyyy').format(dateVal.toDate());
      } else if (dateVal is DateTime) {
        formattedDate = DateFormat('dd MMMM yyyy').format(dateVal);
      }
    }

    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Column(
            children: [
              // --- PREMIUM HEADER ---
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 10,
                ),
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
                    Text(
                      data['type'] == 'News' ? "News Info" : "Update Details",
                      style: const TextStyle(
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

              // --- CONTENT ---
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 10,
                  ),
                  child: Column(
                    children: [
                      GlassContainer(
                        borderRadius: 25, // Matched your home page radius
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // 1. IMAGE SECTION (Improved rendering)
                            if (data['imageUrl'] != null &&
                                data['imageUrl'].toString().isNotEmpty)
                              ClipRRect(
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(25),
                                ),
                                child: Image.network(
                                  data['imageUrl'],
                                  height: 220,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) =>
                                      Container(
                                        height: 100,
                                        color: Colors.white10,
                                        child: const Icon(
                                          Icons.broken_image,
                                          color: Colors.white24,
                                        ),
                                      ),
                                ),
                              ),

                            Padding(
                              padding: const EdgeInsets.all(24.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Title
                                  Text(
                                    data['title'] ?? "No Title",
                                    style: const TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                      height: 1.2,
                                    ),
                                  ),
                                  const SizedBox(height: 15),

                                  // Meta Info Row
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.calendar_today,
                                        size: 14,
                                        color: Colors.blueAccent,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        formattedDate,
                                        style: const TextStyle(
                                          color: Colors.white60,
                                          fontSize: 12,
                                        ),
                                      ),
                                      const SizedBox(width: 15),
                                      const Icon(
                                        Icons.person_outline,
                                        size: 14,
                                        color: Colors.blueAccent,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          data['author'] ?? 'University Admin',
                                          style: const TextStyle(
                                            color: Colors.white60,
                                            fontSize: 12,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),

                                  const Divider(
                                    color: Colors.white12,
                                    height: 40,
                                  ),

                                  // Body Text
                                  Text(
                                    data['content'] ?? "No content available.",
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 15,
                                      height: 1.7,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 20),

                      // --- ATTACHMENT SECTION ---
                      if (data['fileUrl'] != null &&
                          data['fileUrl'].toString().isNotEmpty)
                        GlassContainer(
                          borderRadius: 20,
                          child: Padding(
                            padding: const EdgeInsets.all(20.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.attach_file,
                                      color: Colors.blueAccent,
                                    ),
                                    const SizedBox(width: 10),
                                    const Text(
                                      "Attachments",
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 15),
                                Container(
                                  padding: const EdgeInsets.all(15),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.05),
                                    borderRadius: BorderRadius.circular(15),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.description,
                                        color: Colors.white54,
                                        size: 30,
                                      ),
                                      const SizedBox(width: 15),
                                      Expanded(
                                        child: Text(
                                          data['attachmentName'] ??
                                              "Download Resource",
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ),
                                      IconButton(
                                        onPressed: () => _launchURL(
                                          context,
                                          data['fileUrl'],
                                        ),
                                        icon: const Icon(
                                          Icons.download_for_offline,
                                          color: Colors.blueAccent,
                                          size: 28,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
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

        // --- DASHBOARD (BOTTOM NAV) ---
        bottomNavigationBar: _buildBottomNav(context),
      ),
    );
  }

  // --- HELPER METHODS ---

  Future<void> _launchURL(BuildContext context, String? url) async {
    if (url == null || url.isEmpty) return;
    final Uri uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Could not open file link")),
        );
      }
    }
  }

  Widget _buildBottomNav(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20, left: 24, right: 24),
      child: GlassContainer(
        borderRadius: 30,
        height: 70,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            IconButton(
              icon: const Icon(
                Icons.home_filled,
                color: Colors.white54,
                size: 28,
              ),
              onPressed: () =>
                  Navigator.of(context).popUntil((route) => route.isFirst),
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
            const Icon(Icons.person_outline, color: Colors.white54, size: 28),
          ],
        ),
      ),
    );
  }
}
