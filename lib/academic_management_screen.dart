import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'glass_container.dart';
import 'app_background.dart';
import 'set_target_screen.dart';
import 'timetable_screen.dart';
import 'study_material_screen.dart';

class AcademicManagementScreen extends StatefulWidget {
  const AcademicManagementScreen({super.key});

  @override
  State<AcademicManagementScreen> createState() =>
      _AcademicManagementScreenState();
}

class _AcademicManagementScreenState extends State<AcademicManagementScreen> {
  final User? user = FirebaseAuth.instance.currentUser;

  // --- 1. DIALOG TO EDIT ACADEMIC INFO ---
  void _showEditAcademicInfoDialog(Map<String, dynamic> currentData) {
    final degreeController = TextEditingController(
      text: currentData['degreeName'] ?? "",
    );
    final codeController = TextEditingController(
      text: currentData['degreeCode'] ?? "",
    );
    final sessionController = TextEditingController(
      text: currentData['academicSession'] ?? "2025/2026-1",
    );

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.grey[900],
        title: const Text(
          "Update Academic Info",
          style: TextStyle(color: Colors.white),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildDialogInput(
                degreeController,
                "Degree Name (e.g. Software Engineering)",
              ),
              const SizedBox(height: 10),
              _buildDialogInput(
                codeController,
                "Degree Code (e.g. UW6481004A)",
              ),
              const SizedBox(height: 10),
              _buildDialogInput(
                sessionController,
                "Current Session (e.g. 2025/2026-1)",
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.blueAccent),
            onPressed: () async {
              if (user != null) {
                await FirebaseFirestore.instance
                    .collection('users')
                    .doc(user!.uid)
                    .set({
                      'degreeName': degreeController.text,
                      'degreeCode': codeController.text,
                      'academicSession': sessionController.text,
                      'status': 'ACTIVE',
                    }, SetOptions(merge: true));
              }
              if (mounted) Navigator.pop(context);
            },
            child: const Text("Save", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _buildDialogInput(TextEditingController controller, String hint) {
    return TextField(
      controller: controller,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: hint,
        labelStyle: const TextStyle(color: Colors.white54, fontSize: 12),
        filled: true,
        fillColor: Colors.white10,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: StreamBuilder<DocumentSnapshot>(
            stream: FirebaseFirestore.instance
                .collection('users')
                .doc(user?.uid)
                .snapshots(),
            builder: (context, snapshot) {
              // --- 2. PREPARE DATA (ROBUST PARSING) ---
              Map<String, dynamic> data = {};
              String name = "Student";
              String degree = "Degree Name";
              String code = "Code";
              String session = "Session";
              String status = "ACTIVE";
              String credits = "0";
              String cgpa = "0.00";

              if (snapshot.hasData && snapshot.data!.exists) {
                data = snapshot.data!.data() as Map<String, dynamic>;

                name = data['username'] ?? "Student";
                degree = data['degreeName'] ?? "Software Engineering";
                code = data['degreeCode'] ?? "Update Info";
                session = data['academicSession'] ?? "2025/2026-1";
                status = data['status'] ?? "ACTIVE";

                // --- FIX: Safely parse Numbers ---
                // We convert to String first, then tryParse, to handle both Strings and Numbers in DB
                double rawCgpa =
                    double.tryParse(data['cgpa'].toString()) ?? 0.0;
                int rawCredits =
                    int.tryParse(data['totalCredits'].toString()) ?? 0;

                cgpa = rawCgpa.toStringAsFixed(2);
                credits = rawCredits.toString();
              }

              return Padding(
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
                          "Academic Management",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 20,
                            color: Colors.white,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.edit_note,
                            color: Colors.white,
                            size: 35,
                          ),
                          onPressed: () => _showEditAcademicInfoDialog(data),
                        ),
                      ],
                    ),
                    const SizedBox(height: 30),

                    // --- GREETING ---
                    Text(
                      "Hey $name",
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      "All your academic info at one place",
                      style: TextStyle(fontSize: 16, color: Colors.white70),
                    ),
                    const SizedBox(height: 25),

                    // --- ACADEMIC INFO CARD ---
                    GlassContainer(
                      borderRadius: 20,
                      child: Padding(
                        padding: const EdgeInsets.all(20.0),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        session,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                          color: Colors.white,
                                        ),
                                      ),
                                      const SizedBox(height: 5),
                                      Text(
                                        degree.toUpperCase(),
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                          color: Colors.white70,
                                        ),
                                      ),
                                      Text(
                                        code,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Colors.white54,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.rectangle,
                                    borderRadius: BorderRadius.circular(15),
                                    color: Colors.white.withOpacity(0.1),
                                    border: Border.all(color: Colors.white24),
                                  ),
                                  child: Column(
                                    children: [
                                      const Text(
                                        "CGPA",
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white,
                                        ),
                                      ),
                                      Text(
                                        cgpa,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),
                            Container(
                              padding: const EdgeInsets.all(15),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(15),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  _buildStatusItem("Status", status),
                                  _buildStatusItem("Credit Hours", credits),
                                  _buildStatusItem("Ongoing GPA", cgpa),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 25),

                    // --- MENU GRID ---
                    Expanded(
                      child: SingleChildScrollView(
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: GestureDetector(
                                    onTap: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            const SetTargetScreen(),
                                      ),
                                    ),
                                    child: _buildGlassMenuCard(
                                      icon: Icons.emoji_events_outlined,
                                      title: "Set target",
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 15),
                                Expanded(
                                  child: GestureDetector(
                                    onTap: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            const TimetableScreen(),
                                      ),
                                    ),
                                    child: _buildGlassMenuCard(
                                      icon: Icons.calendar_today_outlined,
                                      title: "Timetable\nMgmt",
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 15),
                            GestureDetector(
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      const StudyMaterialScreen(),
                                ),
                              ),
                              child: _buildGlassMenuCard(
                                icon: Icons.menu_book_outlined,
                                title: "Study Materials",
                                isWide: true,
                              ),
                            ),
                            const SizedBox(height: 20),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildStatusItem(String label, String value) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 10, color: Colors.white54),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
            color: Colors.white,
          ),
        ),
      ],
    );
  }

  Widget _buildGlassMenuCard({
    required IconData icon,
    required String title,
    bool isWide = false,
  }) {
    return GlassContainer(
      height: 130,
      borderRadius: 20,
      child: Center(
        child: isWide
            ? Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 40, color: Colors.white),
                  const SizedBox(width: 15),
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      fontSize: 16,
                    ),
                  ),
                ],
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 40, color: Colors.white),
                  const SizedBox(height: 10),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
