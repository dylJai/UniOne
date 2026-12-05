import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'glass_container.dart';
import 'app_background.dart';
import 'course_detail_screen.dart';

class StudyMaterialScreen extends StatefulWidget {
  const StudyMaterialScreen({super.key});

  @override
  State<StudyMaterialScreen> createState() => _StudyMaterialScreenState();
}

class _StudyMaterialScreenState extends State<StudyMaterialScreen> {
  // Get current user ID to save data specifically for them
  final User? user = FirebaseAuth.instance.currentUser;

  // --- 1. FUNCTION TO ADD COURSE TO FIREBASE ---
  Future<void> _addCourse(
    String code,
    String name,
    String group,
    String level,
    String location,
  ) async {
    if (user == null) return;

    try {
      // Navigate to: users -> [userID] -> courses -> [new document]
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user!.uid)
          .collection('courses')
          .add({
            "code": code,
            "name": name,
            "group": group,
            "level": level,
            "location": location,
            "createdAt": FieldValue.serverTimestamp(), // Good for sorting
          });
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error adding course: $e")));
    }
  }

  void _showAddCourseDialog() {
    final TextEditingController codeController = TextEditingController();
    final TextEditingController nameController = TextEditingController();
    final TextEditingController groupController = TextEditingController();
    final TextEditingController locationController = TextEditingController();
    String selectedLevel = "Undergraduate";

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: Colors.grey[900],
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text(
            "Add New Course",
            style: TextStyle(color: Colors.white),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildDialogInput(codeController, "Course Code (e.g. TMF3413)"),
                const SizedBox(height: 15),
                _buildDialogInput(nameController, "Course Name"),
                const SizedBox(height: 15),
                _buildDialogInput(groupController, "Group Number (e.g. G1)"),
                const SizedBox(height: 15),
                _buildDialogInput(locationController, "Location (e.g. CTF1)"),
                const SizedBox(height: 20),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    "Level",
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ),
                const SizedBox(height: 5),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: Colors.white10,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: selectedLevel,
                      dropdownColor: Colors.grey[800],
                      isExpanded: true,
                      style: const TextStyle(color: Colors.white),
                      items: ["Undergraduate", "Postgraduate"]
                          .map(
                            (e) => DropdownMenuItem(value: e, child: Text(e)),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null)
                          setDialogState(() => selectedLevel = val);
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                "CANCEL",
                style: TextStyle(color: Colors.white54),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blueAccent,
              ),
              onPressed: () {
                if (codeController.text.isNotEmpty &&
                    nameController.text.isNotEmpty) {
                  // Call the Firebase function
                  _addCourse(
                    codeController.text,
                    nameController.text,
                    groupController.text,
                    selectedLevel,
                    locationController.text,
                  );
                  Navigator.pop(context);
                }
              },
              child: const Text("ADD", style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDialogInput(TextEditingController controller, String hint) {
    return TextField(
      controller: controller,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Colors.white30),
        filled: true,
        fillColor: Colors.white10,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 15,
          vertical: 15,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,

        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: Colors.blueAccent,
          icon: const Icon(Icons.add, color: Colors.white),
          label: const Text(
            "Add Course",
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
          onPressed: _showAddCourseDialog,
        ),

        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 24.0,
              vertical: 10.0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 10),

                // --- HEADER ---
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.arrow_back,
                        color: Colors.white,
                        size: 30,
                      ),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const Text(
                      "Study Materials",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 20,
                        color: Colors.white,
                      ),
                    ),
                    const Icon(Icons.menu_book, color: Colors.white, size: 35),
                  ],
                ),
                const SizedBox(height: 35),

                // --- DASHBOARD TITLE ---
                const Text(
                  "Dashboard",
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const Text(
                  "List of courses taken",
                  style: TextStyle(fontSize: 14, color: Colors.white70),
                ),
                const SizedBox(height: 20),

                // --- 2. COURSE LIST (StreamBuilder) ---
                Expanded(
                  child: user == null
                      ? const Center(
                          child: Text(
                            "Please login to see courses",
                            style: TextStyle(color: Colors.white),
                          ),
                        )
                      : StreamBuilder<QuerySnapshot>(
                          // Listen to the specific user's courses
                          stream: FirebaseFirestore.instance
                              .collection('users')
                              .doc(user!.uid)
                              .collection('courses')
                              .orderBy(
                                'createdAt',
                                descending: true,
                              ) // Newest first
                              .snapshots(),
                          builder: (context, snapshot) {
                            if (snapshot.connectionState ==
                                ConnectionState.waiting) {
                              return const Center(
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                ),
                              );
                            }

                            if (snapshot.hasError) {
                              return const Center(
                                child: Text(
                                  "Error loading courses",
                                  style: TextStyle(color: Colors.red),
                                ),
                              );
                            }

                            if (!snapshot.hasData ||
                                snapshot.data!.docs.isEmpty) {
                              return const Center(
                                child: Text(
                                  "No courses added yet.",
                                  style: TextStyle(color: Colors.white54),
                                ),
                              );
                            }

                            final courses = snapshot.data!.docs;

                            return ListView.builder(
                              itemCount: courses.length,
                              itemBuilder: (context, index) {
                                // Get data from Firebase document
                                final data =
                                    courses[index].data()
                                        as Map<String, dynamic>;

                                // --- VITAL UPDATE: Get the Doc ID ---
                                final docId = courses[index].id;

                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 20.0),
                                  // Pass the ID to the card builder
                                  child: _buildWideCourseCard(data, docId),
                                );
                              },
                            );
                          },
                        ),
                ),

                const SizedBox(height: 60),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Updated to accept docId
  Widget _buildWideCourseCard(Map<String, dynamic> course, String docId) {
    return GestureDetector(
      onTap: () {
        // --- NAVIGATE TO COURSE DETAIL SCREEN ---
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => CourseDetailScreen(
              docId: docId, // <--- Passing the ID here
              courseCode: course['code'] ?? "N/A",
              courseName: course['name'] ?? "Unknown",
              section: course['group'] ?? "G1",
              location: course['location'] ?? "",
              level: course['level'] ?? "",
            ),
          ),
        );
      },
      child: GlassContainer(
        height: 180,
        borderRadius: 25,
        child: Padding(
          padding: const EdgeInsets.all(25.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // --- Left Side: Course Info ---
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      course['code'] ?? "N/A",
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 26,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      course['name'] ?? "Unknown Course",
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.white,
                        fontWeight: FontWeight.w500,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Text(
                          "${course['group'] ?? 'G1'} • ",
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.white70,
                          ),
                        ),
                        Text(
                          course['level'] ?? "Undergraduate",
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on,
                          size: 12,
                          color: Colors.white54,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            course['location'] ?? "No location",
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.white54,
                              fontStyle: FontStyle.italic,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // --- Right Side: Action Icons ---
              Row(
                children: [
                  _buildCircularIconButton(Icons.visibility_off_outlined),
                  const SizedBox(width: 10),
                  _buildCircularIconButton(Icons.star_border_outlined),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCircularIconButton(IconData icon) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withOpacity(0.1),
        border: Border.all(color: Colors.white30, width: 1),
      ),
      child: Icon(icon, color: Colors.white, size: 20),
    );
  }
}
