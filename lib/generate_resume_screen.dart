import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw; // The PDF builder
import 'package:printing/printing.dart'; // The Printer/Saver
import 'glass_container.dart';
import 'app_background.dart';

class GenerateResumeScreen extends StatefulWidget {
  const GenerateResumeScreen({super.key});

  @override
  State<GenerateResumeScreen> createState() => _GenerateResumeScreenState();
}

class _GenerateResumeScreenState extends State<GenerateResumeScreen> {
  String _selectedResumeType = 'Corporate'; // Default
  bool _isGenerating = false;
  final User? user = FirebaseAuth.instance.currentUser;

  // --- MAIN GENERATOR FUNCTION ---
  Future<void> _generateAndDownloadPdf() async {
    if (user == null) return;
    setState(() => _isGenerating = true);

    try {
      // 1. Fetch User Data
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user!.uid)
          .get();
      final userData = userDoc.data() ?? {};
      final String name = userData['fullName'] ?? "Student Name";
      final String email = user!.email ?? "email@example.com";
      final String matric = userData['matricNumber'] ?? "N/A";

      // 2. Fetch Achievements
      final achievementSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(user!.uid)
          .collection('achievements')
          .orderBy('date', descending: true)
          .get();

      // 3. Create PDF Document
      final pdf = pw.Document();

      // 4. Decide Layout based on Selection
      if (_selectedResumeType == 'Creative') {
        // --- CREATIVE LAYOUT ---
        pdf.addPage(
          pw.Page(
            pageFormat: PdfPageFormat.a4,
            margin: pw.EdgeInsets.zero, // Full bleed for color headers
            build: (pw.Context context) {
              return _buildCreativeLayout(
                name,
                email,
                matric,
                achievementSnapshot.docs,
              );
            },
          ),
        );
      } else {
        // --- CORPORATE LAYOUT ---
        pdf.addPage(
          pw.Page(
            pageFormat: PdfPageFormat.a4,
            margin: const pw.EdgeInsets.all(32), // Standard margins
            build: (pw.Context context) {
              return _buildCorporateLayout(
                name,
                email,
                matric,
                achievementSnapshot.docs,
              );
            },
          ),
        );
      }

      // 5. Open Share/Print Dialog
      await Printing.layoutPdf(
        onLayout: (PdfPageFormat format) async => pdf.save(),
        name: 'Resume_$name.pdf',
      );
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error: $e")));
    } finally {
      setState(() => _isGenerating = false);
    }
  }

  // --- LAYOUT 1: CORPORATE (Clean, B&W, Formal) ---
  pw.Widget _buildCorporateLayout(
    String name,
    String email,
    String matric,
    List<QueryDocumentSnapshot> achievements,
  ) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        // Formal Header
        pw.Header(
          level: 0,
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    name.toUpperCase(),
                    style: pw.TextStyle(
                      fontSize: 24,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text("Matric No: $matric"),
                  pw.Text(email),
                ],
              ),
              pw.Text(
                "RESUME",
                style: pw.TextStyle(fontSize: 20, color: PdfColors.grey600),
              ),
            ],
          ),
        ),
        pw.SizedBox(height: 20),

        // Education Section
        pw.Text(
          "EDUCATION",
          style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
        ),
        pw.Divider(color: PdfColors.black),
        pw.Text(
          "Universiti Malaysia Sarawak (UNIMAS)",
          style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
        ),
        pw.Text("Bachelor of Computer Science (Software Engineering)"),
        pw.Text("Current CGPA: 4.00 (Example)"),
        pw.SizedBox(height: 20),

        // Achievements Section
        pw.Text(
          "ACHIEVEMENTS & AWARDS",
          style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
        ),
        pw.Divider(color: PdfColors.black),
        ...achievements.map((doc) {
          final data = doc.data() as Map<String, dynamic>;
          return pw.Container(
            margin: const pw.EdgeInsets.only(bottom: 12),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      "• ${data['title'] ?? "Untitled"}",
                      style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                    ),
                    pw.Text(
                      data['date'] ?? "",
                      style: const pw.TextStyle(
                        fontSize: 10,
                        color: PdfColors.grey700,
                      ),
                    ),
                  ],
                ),
                pw.Padding(
                  padding: const pw.EdgeInsets.only(left: 10),
                  child: pw.Text(
                    data['category'] ?? "General",
                    style: const pw.TextStyle(
                      fontSize: 10,
                      color: PdfColors.grey700,
                    ),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ],
    );
  }

  // --- LAYOUT 2: CREATIVE (Colorful, Modern) ---
  pw.Widget _buildCreativeLayout(
    String name,
    String email,
    String matric,
    List<QueryDocumentSnapshot> achievements,
  ) {
    return pw.Column(
      children: [
        // Colorful Top Banner
        pw.Container(
          padding: const pw.EdgeInsets.all(32),
          color: PdfColors.blue700,
          width: double.infinity,
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                name,
                style: pw.TextStyle(
                  fontSize: 30,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.white,
                ),
              ),
              pw.SizedBox(height: 5),
              pw.Text(
                "Software Engineering Student",
                style: pw.TextStyle(fontSize: 14, color: PdfColors.white),
              ),
              pw.SizedBox(height: 10),
              pw.Text(
                "$email  |  $matric",
                style: pw.TextStyle(fontSize: 12, color: PdfColors.grey200),
              ),
            ],
          ),
        ),

        // Body Content
        pw.Padding(
          padding: const pw.EdgeInsets.all(32),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Education
              pw.Text(
                "Education",
                style: pw.TextStyle(
                  fontSize: 18,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.blue700,
                ),
              ),
              pw.SizedBox(height: 5),
              pw.Container(height: 2, width: 40, color: PdfColors.blueAccent),
              pw.SizedBox(height: 10),
              pw.Text(
                "Universiti Malaysia Sarawak (UNIMAS)",
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
              ),
              pw.Text(
                "Bachelor of Computer Science (Software Engineering)",
                style: const pw.TextStyle(color: PdfColors.grey700),
              ),
              pw.SizedBox(height: 25),

              // Achievements
              pw.Text(
                "Portfolio Highlights",
                style: pw.TextStyle(
                  fontSize: 18,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.blue700,
                ),
              ),
              pw.SizedBox(height: 5),
              pw.Container(height: 2, width: 40, color: PdfColors.blueAccent),
              pw.SizedBox(height: 15),

              ...achievements.map((doc) {
                final data = doc.data() as Map<String, dynamic>;
                return pw.Container(
                  margin: const pw.EdgeInsets.only(bottom: 15),
                  padding: const pw.EdgeInsets.only(left: 10),
                  decoration: const pw.BoxDecoration(
                    border: pw.Border(
                      left: pw.BorderSide(
                        color: PdfColors.blueAccent,
                        width: 2,
                      ),
                    ),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        data['title'] ?? "Untitled",
                        style: pw.TextStyle(
                          fontSize: 14,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.Text(
                        "${data['category']}  •  ${data['date']}",
                        style: const pw.TextStyle(
                          fontSize: 10,
                          color: PdfColors.grey600,
                        ),
                      ),
                      if (data['description'] != null)
                        pw.Padding(
                          padding: const pw.EdgeInsets.only(top: 2),
                          child: pw.Text(
                            data['description'],
                            style: const pw.TextStyle(fontSize: 10),
                          ),
                        ),
                    ],
                  ),
                );
              }).toList(),
            ],
          ),
        ),
      ],
    );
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
                        const Text(
                          'Choose template style:',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        _buildResumeTypeSelection(),
                        const SizedBox(height: 20),
                        _buildProcessingCard(),
                        const SizedBox(height: 20),
                        _buildFinalActionBar(),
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
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          GestureDetector(
            onTap: () => Navigator.of(context).pop(),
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
          const Text(
            'Generate Resume',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(width: 45),
        ],
      ),
    );
  }

  Widget _buildResumeTypeSelection() {
    return Row(
      children: [
        _buildTypeButton('Corporate'),
        const SizedBox(width: 12),
        _buildTypeButton('Creative'),
      ],
    );
  }

  Widget _buildTypeButton(String type) {
    final isSelected = _selectedResumeType == type;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedResumeType = type),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected
                ? Colors.blueAccent
                : Colors.white.withOpacity(0.1),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(
              color: isSelected ? Colors.blueAccent : Colors.white30,
            ),
          ),
          child: Center(
            child: Text(
              type,
              style: TextStyle(
                color: Colors.white,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProcessingCard() {
    return GlassContainer(
      borderRadius: 20,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Ready to Generate',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'This will compile your Profile info, Education, and Achievement list into a PDF.',
              style: TextStyle(color: Colors.white70, fontSize: 14),
            ),
            const SizedBox(height: 20),
            Center(
              child: Icon(
                Icons.picture_as_pdf,
                size: 60,
                color: Colors.white.withOpacity(0.5),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFinalActionBar() {
    return GestureDetector(
      onTap: _isGenerating ? null : _generateAndDownloadPdf,
      child: Container(
        height: 60,
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Colors.blueAccent, Colors.lightBlueAccent],
          ),
          borderRadius: BorderRadius.circular(25),
          boxShadow: [
            BoxShadow(
              color: Colors.blueAccent.withOpacity(0.4),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Center(
          child: _isGenerating
              ? const CircularProgressIndicator(color: Colors.white)
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
                    Icon(Icons.download, color: Colors.white),
                    SizedBox(width: 10),
                    Text(
                      'GENERATE & DOWNLOAD',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
