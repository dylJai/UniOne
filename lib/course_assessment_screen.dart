import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'glass_container.dart'; // Make sure this exists
import 'app_background.dart'; // Make sure this exists

class CourseAssessmentScreen extends StatefulWidget {
  final String courseId;
  final String courseCode;
  final String courseName;

  const CourseAssessmentScreen({
    super.key,
    required this.courseId,
    required this.courseCode,
    required this.courseName,
  });

  @override
  State<CourseAssessmentScreen> createState() => _CourseAssessmentScreenState();
}

class _CourseAssessmentScreenState extends State<CourseAssessmentScreen> {
  final User? user = FirebaseAuth.instance.currentUser;

  // --- 1. FUNCTION: Edit Target Grade (e.g. Change B to A) ---
  void _editTarget(String currentTarget) {
    String newTarget = currentTarget;
    final List<String> grades = [
      "A",
      "A-",
      "B+",
      "B",
      "B-",
      "C+",
      "C",
      "D",
      "E",
      "F",
    ];

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.grey[900],
        title: const Text(
          "Set Target Grade",
          style: TextStyle(color: Colors.white),
        ),
        content: DropdownButtonFormField<String>(
          value: grades.contains(currentTarget) ? currentTarget : "A",
          dropdownColor: Colors.grey[800],
          items: grades
              .map(
                (g) => DropdownMenuItem(
                  value: g,
                  child: Text(g, style: const TextStyle(color: Colors.white)),
                ),
              )
              .toList(),
          onChanged: (val) => newTarget = val!,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.blueAccent),
            onPressed: () {
              // Update the Course Document
              FirebaseFirestore.instance
                  .collection('users')
                  .doc(user!.uid)
                  .collection('courses')
                  .doc(widget.courseId)
                  .update({"targetGrade": newTarget});
              Navigator.pop(context);
            },
            child: const Text("Save", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // --- 2. FUNCTION: Add or Edit Assessment (Quiz, Test, etc.) ---
  void _showAddEditDialog({
    String? docId,
    String? currentTitle,
    String? currentActual,
    String? currentTotal,
  }) {
    final titleController = TextEditingController(text: currentTitle);
    final actualController = TextEditingController(text: currentActual);
    final totalController = TextEditingController(text: currentTotal);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.grey[900],
        title: Text(
          docId == null ? "Add Assessment" : "Edit Assessment",
          style: const TextStyle(color: Colors.white),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildDialogInput(titleController, "Title (e.g. Quiz 1)"),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _buildDialogInput(
                    actualController,
                    "Your Marks",
                    isNumber: true,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildDialogInput(
                    totalController,
                    "Total Marks",
                    isNumber: true,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.blueAccent),
            onPressed: () async {
              if (titleController.text.isEmpty || actualController.text.isEmpty)
                return;

              final data = {
                "title": titleController.text,
                "actual": double.tryParse(actualController.text) ?? 0.0,
                "total": double.tryParse(totalController.text) ?? 0.0,
                "date": DateFormat('d MMMM yyyy').format(DateTime.now()),
                "createdAt": FieldValue.serverTimestamp(),
              };

              if (docId == null) {
                // Add New Assessment
                await FirebaseFirestore.instance
                    .collection('users')
                    .doc(user!.uid)
                    .collection('courses')
                    .doc(widget.courseId)
                    .collection('assessments')
                    .add(data);
              } else {
                // Update Existing
                await FirebaseFirestore.instance
                    .collection('users')
                    .doc(user!.uid)
                    .collection('courses')
                    .doc(widget.courseId)
                    .collection('assessments')
                    .doc(docId)
                    .update(data);
              }
              if (mounted) Navigator.pop(context);
            },
            child: const Text("Save", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _buildDialogInput(
    TextEditingController controller,
    String hint, {
    bool isNumber = false,
  }) {
    return TextField(
      controller: controller,
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Colors.white54),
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
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 24.0,
              vertical: 10.0,
            ),
            child: Column(
              children: [
                const SizedBox(height: 10),
                // Header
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
                      "Assessment",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 20,
                        color: Colors.white,
                      ),
                    ),
                    const Icon(Icons.school, color: Colors.white, size: 35),
                  ],
                ),
                const SizedBox(height: 20),

                // --- MAIN CONTENT ---
                Expanded(
                  child: StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('users')
                        .doc(user!.uid)
                        .collection('courses')
                        .doc(widget.courseId)
                        .collection('assessments')
                        .orderBy('createdAt')
                        .snapshots(),
                    builder: (context, snapshot) {
                      // Calculate Totals dynamically
                      double totalActual = 0.0;
                      double totalMax = 0.0;

                      if (snapshot.hasData) {
                        for (var doc in snapshot.data!.docs) {
                          totalActual += (doc['actual'] ?? 0.0);
                          totalMax += (doc['total'] ?? 0.0);
                        }
                      }

                      return Column(
                        children: [
                          // 1. Course Info & Target Card
                          _buildCourseHeaderCard(totalActual, totalMax),
                          const SizedBox(height: 20),

                          // 2. Section Header + Add Button
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                "Assessments",
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  color: Colors.white,
                                ),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.add_circle,
                                  color: Colors.blueAccent,
                                  size: 30,
                                ),
                                onPressed: () => _showAddEditDialog(),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),

                          // 3. List of Assessments
                          Expanded(
                            child:
                                (!snapshot.hasData ||
                                    snapshot.data!.docs.isEmpty)
                                ? const Center(
                                    child: Text(
                                      "No assessments added yet.",
                                      style: TextStyle(color: Colors.white54),
                                    ),
                                  )
                                : ListView.builder(
                                    itemCount: snapshot.data!.docs.length,
                                    itemBuilder: (context, index) {
                                      final doc = snapshot.data!.docs[index];
                                      return Padding(
                                        padding: const EdgeInsets.only(
                                          bottom: 15.0,
                                        ),
                                        child: _buildAssessmentCard(doc),
                                      );
                                    },
                                  ),
                          ),
                        ],
                      );
                    },
                  ),
                ),

                const SizedBox(height: 20),
                Center(
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blueAccent,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 60,
                        vertical: 12,
                      ),
                    ),
                    child: const Text(
                      "Done",
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCourseHeaderCard(double totalActual, double totalMax) {
    // Read the Target Grade from the Course Document
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(user!.uid)
          .collection('courses')
          .doc(widget.courseId)
          .snapshots(),
      builder: (context, snapshot) {
        String targetGrade = "A"; // Default
        if (snapshot.hasData && snapshot.data!.exists) {
          final data = snapshot.data!.data() as Map<String, dynamic>;
          targetGrade = data['targetGrade'] ?? "A";
        }

        return GlassContainer(
          borderRadius: 20,
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.courseCode,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      widget.courseName,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.white70,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.white24),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        "Carry Marks: ${totalActual.toStringAsFixed(1)}/${totalMax.toStringAsFixed(1)}",
                        style: const TextStyle(
                          fontSize: 10,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        "Target",
                        style: TextStyle(fontSize: 10, color: Colors.white70),
                      ),
                      Text(
                        targetGrade,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 24,
                          color: Colors.white,
                        ),
                      ),
                      GestureDetector(
                        onTap: () => _editTarget(targetGrade),
                        child: const Icon(
                          Icons.edit,
                          size: 16,
                          color: Colors.blueAccent,
                        ),
                      ),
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

  Widget _buildAssessmentCard(QueryDocumentSnapshot doc) {
    return GestureDetector(
      onTap: () => _showAddEditDialog(
        docId: doc.id,
        currentTitle: doc['title'],
        currentActual: doc['actual'].toString(),
        currentTotal: doc['total'].toString(),
      ),
      child: GlassContainer(
        borderRadius: 20,
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    doc['title'],
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    doc['date'] ?? "",
                    style: const TextStyle(fontSize: 10, color: Colors.white54),
                  ),
                ],
              ),
              Column(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 15,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white24),
                    ),
                    child: Text(
                      "Score: ${doc['actual']}/${doc['total']}",
                      style: const TextStyle(fontSize: 12, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
