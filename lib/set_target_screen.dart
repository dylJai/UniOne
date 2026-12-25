import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fl_chart/fl_chart.dart';
import 'glass_container.dart';
import 'app_background.dart';
import 'set_target_result_screen.dart';

class SetTargetScreen extends StatefulWidget {
  const SetTargetScreen({super.key});

  @override
  State<SetTargetScreen> createState() => _SetTargetScreenState();
}

class _SetTargetScreenState extends State<SetTargetScreen> {
  final TextEditingController _targetController = TextEditingController();
  final User? user = FirebaseAuth.instance.currentUser;
  bool _isUploading = false;

  @override
  void initState() {
    super.initState();
    _fetchExistingTarget();
  }

  Future<void> _fetchExistingTarget() async {
    if (user == null) return;
    try {
      DocumentSnapshot doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user!.uid)
          .collection('goals')
          .doc('current_target')
          .get();

      if (doc.exists && doc.data() != null) {
        final data = doc.data() as Map<String, dynamic>;
        setState(() {
          _targetController.text = data['target_gpa'] ?? "";
        });
      }
    } catch (e) {
      print("Error fetching target: $e");
    }
  }

  // --- 1. CRITICAL: CALCULATE CGPA & TOTAL CREDITS ---
  Future<void> _recalculateProfile() async {
    if (user == null) return;

    // Fetch all semester records
    final snapshot = await FirebaseFirestore.instance
        .collection('users')
        .doc(user!.uid)
        .collection('semesters')
        .get();

    /*
    SIMULATED CR-04: Isolate credit-weighted CGPA calculation into a labelled helper
    to decouple calculation logic from Firestore/screen code (see Issue #8).
    double _calculateWeightedCgpa(double totalQualityPoints, int totalCredits) => 
        totalCredits > 0 ? totalQualityPoints / totalCredits : 0.0;
    */
    double totalQualityPoints = 0;
    int totalCredits = 0;

    for (var doc in snapshot.docs) {
      final data = doc.data();
      double gpa = (data['gpa'] ?? 0.0).toDouble();
      int credits = (data['credits'] ?? 0)
          .toInt(); // We need to ensure we save credits!

      totalQualityPoints += (gpa * credits);
      totalCredits += credits;
    }

    double calculatedCGPA = 0.0;
    if (totalCredits > 0) {
      calculatedCGPA = totalQualityPoints / totalCredits;
    }

    // Update the Main User Document automatically
    await FirebaseFirestore.instance.collection('users').doc(user!.uid).set({
      'cgpa': double.parse(calculatedCGPA.toStringAsFixed(2)),
      'totalCredits': totalCredits,
    }, SetOptions(merge: true));
  }

  // --- 2. UPDATED ADD DIALOG (Asks for Credits now) ---
  void _showAddSemesterDialog() {
    final semController = TextEditingController();
    final gpaController = TextEditingController();
    final creditsController = TextEditingController(); // <--- NEW

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.grey[900],
        title: const Text(
          "Add Past Result",
          style: TextStyle(color: Colors.white),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildDialogInput(
              semController,
              "Semester No. (e.g. 1)",
              isNumber: true,
            ),
            const SizedBox(height: 10),
            _buildDialogInput(gpaController, "GPA (e.g. 3.50)", isNumber: true),
            const SizedBox(height: 10),
            _buildDialogInput(
              creditsController,
              "Credit Hours (e.g. 18)",
              isNumber: true,
            ), // <--- NEW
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
              if (semController.text.isNotEmpty &&
                  gpaController.text.isNotEmpty &&
                  creditsController.text.isNotEmpty) {
                // 1. Add Semester
                await FirebaseFirestore.instance
                    .collection('users')
                    .doc(user!.uid)
                    .collection('semesters')
                    .add({
                      'semester_number': int.parse(semController.text),
                      'gpa': double.parse(gpaController.text),
                      'credits': int.parse(
                        creditsController.text,
                      ), // Save credits
                      'createdAt': FieldValue.serverTimestamp(),
                    });

                // 2. Recalculate CGPA immediately
                await _recalculateProfile();

                if (mounted) Navigator.pop(context);
              }
            },
            child: const Text("Add", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // --- 3. UPDATED EDIT PROFILE (Only allows editing Grad Credits) ---
  void _showEditProfileDialog(Map<String, dynamic> currentData) {
    // We removed CGPA and Total Credits from here because they are automatic now!
    final creditsGradController = TextEditingController(
      text: (currentData['creditsToGraduate'] ?? 128).toString(),
    );

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.grey[900],
        title: const Text(
          "Update Requirements",
          style: TextStyle(color: Colors.white),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                "CGPA and Credits Taken are calculated automatically based on your Past Results.",
                style: TextStyle(color: Colors.white54, fontSize: 12),
              ),
              const SizedBox(height: 15),
              _buildDialogInput(
                creditsGradController,
                "Credits Needed to Graduate",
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
              await FirebaseFirestore.instance
                  .collection('users')
                  .doc(user!.uid)
                  .set({
                    'creditsToGraduate':
                        int.tryParse(creditsGradController.text) ?? 120,
                  }, SetOptions(merge: true));
              if (mounted) Navigator.pop(context);
            },
            child: const Text("Save", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // --- 4. UPDATED DELETE (Recalculates after delete) ---
  Future<void> _deleteSemester(String docId) async {
    await FirebaseFirestore.instance
        .collection('users')
        .doc(user!.uid)
        .collection('semesters')
        .doc(docId)
        .delete();

    // Recalculate after deleting
    await _recalculateProfile();
  }

  Future<void> _saveTarget() async {
    if (user == null) return;
    if (_targetController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please enter a target GPA")),
      );
      return;
    }
    setState(() => _isUploading = true);
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user!.uid)
          .collection('goals')
          .doc('current_target')
          .set({
            "target_gpa": _targetController.text,
            "updatedAt": FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));

      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const SetTargetResultScreen(),
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error: $e")));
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
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 24.0,
              vertical: 10.0,
            ),
            child: Column(
              children: [
                const SizedBox(height: 10),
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
                      "Set Target",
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

                Expanded(
                  child: ListView(
                    children: [
                      // --- CHART SECTION ---
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            "Overall GPA Trend",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: Colors.white,
                            ),
                          ),
                          GestureDetector(
                            onTap: _showAddSemesterDialog,
                            child: Container(
                              padding: const EdgeInsets.all(5),
                              decoration: BoxDecoration(
                                color: Colors.blueAccent.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(
                                Icons.add,
                                color: Colors.blueAccent,
                                size: 20,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      SizedBox(height: 220, child: _buildGPAChart()),
                      const SizedBox(height: 20),

                      // --- ACADEMIC INFO CARD (Auto-Calculated) ---
                      StreamBuilder<DocumentSnapshot>(
                        stream: FirebaseFirestore.instance
                            .collection('users')
                            .doc(user!.uid)
                            .snapshots(),
                        builder: (context, snapshot) {
                          Map<String, dynamic> data = {};
                          String cgpa = "0.00";
                          String credits = "0";
                          String gradCredits = "120";

                          if (snapshot.hasData && snapshot.data!.exists) {
                            data =
                                snapshot.data!.data() as Map<String, dynamic>;
                            cgpa = (data['cgpa'] ?? 0.0).toStringAsFixed(2);
                            credits = (data['totalCredits'] ?? 0).toString();
                            gradCredits = (data['creditsToGraduate'] ?? 120)
                                .toString();
                          }

                          return Stack(
                            children: [
                              GlassContainer(
                                borderRadius: 20,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 20,
                                    horizontal: 20,
                                  ),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceEvenly,
                                    children: [
                                      _buildCreditInfo(
                                        "Total Credits",
                                        credits,
                                      ),
                                      Container(
                                        height: 30,
                                        width: 1,
                                        color: Colors.white24,
                                      ),
                                      _buildCreditInfo("Required", gradCredits),
                                      Container(
                                        height: 30,
                                        width: 1,
                                        color: Colors.white24,
                                      ),
                                      _buildCreditInfo("Current CGPA", cgpa),
                                    ],
                                  ),
                                ),
                              ),
                              Positioned(
                                right: 5,
                                top: 5,
                                child: IconButton(
                                  icon: const Icon(
                                    Icons.edit,
                                    size: 16,
                                    color: Colors.blueAccent,
                                  ),
                                  onPressed: () => _showEditProfileDialog(data),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 20),

                      // --- PAST RESULTS LIST ---
                      const Text(
                        "Past Results",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 10),
                      StreamBuilder<QuerySnapshot>(
                        stream: FirebaseFirestore.instance
                            .collection('users')
                            .doc(user!.uid)
                            .collection('semesters')
                            .orderBy('semester_number', descending: true)
                            .snapshots(),
                        builder: (context, snapshot) {
                          if (!snapshot.hasData ||
                              snapshot.data!.docs.isEmpty) {
                            return const Padding(
                              padding: EdgeInsets.all(10.0),
                              child: Text(
                                "No past results added yet.",
                                style: TextStyle(
                                  color: Colors.white54,
                                  fontSize: 12,
                                ),
                              ),
                            );
                          }
                          return Column(
                            children: snapshot.data!.docs.map((doc) {
                              final data = doc.data() as Map<String, dynamic>;
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 10.0),
                                child: GlassContainer(
                                  borderRadius: 15,
                                  child: ListTile(
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 20,
                                      vertical: 5,
                                    ),
                                    leading: Container(
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: Colors.blueAccent.withOpacity(
                                          0.2,
                                        ),
                                        shape: BoxShape.circle,
                                      ),
                                      child: Text(
                                        "${data['semester_number']}",
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                    title: Text(
                                      "GPA: ${(data['gpa'] ?? 0).toStringAsFixed(2)}",
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    subtitle: Text(
                                      "Credits: ${data['credits'] ?? 0}",
                                      style: const TextStyle(
                                        color: Colors.white54,
                                        fontSize: 12,
                                      ),
                                    ),
                                    trailing: IconButton(
                                      icon: const Icon(
                                        Icons.delete_outline,
                                        color: Colors.redAccent,
                                        size: 20,
                                      ),
                                      onPressed: () => _deleteSemester(doc.id),
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          );
                        },
                      ),
                      const SizedBox(height: 30),

                      // --- TARGET INPUT ---
                      const Text(
                        "Set New Target",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 10),
                      GlassContainer(
                        borderRadius: 20,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: TextField(
                            controller: _targetController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                            ),
                            textAlign: TextAlign.center,
                            decoration: const InputDecoration(
                              border: InputBorder.none,
                              hintText: "Enter GPA (e.g. 3.80)",
                              hintStyle: TextStyle(color: Colors.white30),
                              contentPadding: EdgeInsets.symmetric(
                                vertical: 15,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 30),

                      Center(
                        child: ElevatedButton(
                          onPressed: _isUploading ? null : _saveTarget,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blueAccent,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 60,
                              vertical: 15,
                            ),
                          ),
                          child: _isUploading
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text(
                                  "Set Target",
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGPAChart() {
    if (user == null) return const Center(child: Text("Login to view chart"));

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(user!.uid)
          .collection('semesters')
          .orderBy('semester_number')
          .snapshots(),
      builder: (context, snapshot) {
        List<FlSpot> spots = [];
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          spots = const [FlSpot(1, 0), FlSpot(2, 0)];
        } else {
          spots = snapshot.data!.docs.map((doc) {
            final data = doc.data() as Map<String, dynamic>;
            return FlSpot(
              (data['semester_number'] ?? 0).toDouble(),
              (data['gpa'] ?? 0.0).toDouble(),
            );
          }).toList();
        }

        return GlassContainer(
          borderRadius: 20,
          child: Padding(
            padding: const EdgeInsets.only(
              right: 25,
              left: 10,
              top: 20,
              bottom: 10,
            ),
            child: LineChart(
              LineChartData(
                minX: 1,
                minY: 0,
                maxY: 4.0,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (value) =>
                      FlLine(color: Colors.white10, strokeWidth: 1),
                ),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  topTitles: AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 1,
                      getTitlesWidget: (value, meta) => Padding(
                        padding: const EdgeInsets.only(top: 8.0),
                        child: Text(
                          "Sem ${value.toInt()}",
                          style: const TextStyle(
                            color: Colors.white54,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 1,
                      getTitlesWidget: (value, meta) => Text(
                        value.toStringAsFixed(1),
                        style: const TextStyle(
                          color: Colors.white54,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  ),
                ),
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    gradient: const LinearGradient(
                      colors: [Colors.blueAccent, Colors.purpleAccent],
                    ),
                    barWidth: 4,
                    isStrokeCapRound: true,
                    dotData: FlDotData(show: true),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        colors: [
                          Colors.blueAccent.withOpacity(0.3),
                          Colors.purpleAccent.withOpacity(0.0),
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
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

  Widget _buildCreditInfo(String label, String value) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 10, color: Colors.white70),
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

  Widget _buildDialogInput(
    TextEditingController controller,
    String hint, {
    bool isNumber = false,
  }) {
    return TextField(
      controller: controller,
      keyboardType: isNumber
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.text,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: hint,
        labelStyle: const TextStyle(color: Colors.white54),
        filled: true,
        fillColor: Colors.white10,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}
