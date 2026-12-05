import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'app_background.dart';
import 'glass_container.dart';
import 'lock_selection_page.dart';

class RegistrationScreen extends StatefulWidget {
  const RegistrationScreen({super.key});
  @override
  RegistrationScreenState createState() => RegistrationScreenState();
}

class RegistrationScreenState extends State<RegistrationScreen> {
  // Controllers
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _icController = TextEditingController();
  final TextEditingController _idController =
      TextEditingController(); // Changed from matricController
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _dobController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  bool _isLoading = false;
  String _selectedRole = "Student"; // Default Role

  @override
  void dispose() {
    _nameController.dispose();
    _icController.dispose();
    _idController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _dobController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime(2003),
      firstDate: DateTime(1960), // Extended for Staff
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: Colors.blueAccent,
              onPrimary: Colors.white,
              surface: Color(0xFF1E1E1E),
              onSurface: Colors.white,
            ),
            dialogBackgroundColor: Colors.black87,
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _dobController.text = DateFormat('dd/MM/yyyy').format(picked);
      });
    }
  }

  bool _validateInputs() {
    if (_nameController.text.trim().isEmpty ||
        _icController.text.trim().isEmpty ||
        _idController.text.trim().isEmpty ||
        _emailController.text.trim().isEmpty ||
        _passwordController.text.trim().isEmpty ||
        _phoneController.text.trim().isEmpty ||
        _dobController.text.trim().isEmpty) {
      _showError("Please fill in all fields.");
      return false;
    }

    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    if (!emailRegex.hasMatch(_emailController.text.trim())) {
      _showError("Please enter a valid email address.");
      return false;
    }

    final icRegex = RegExp(r'^\d{12}$');
    if (!icRegex.hasMatch(_icController.text.trim())) {
      _showError("IC must be 12 digits without dashes.");
      return false;
    }

    if (_passwordController.text.trim().length < 6) {
      _showError("Password must be at least 6 characters long.");
      return false;
    }

    return true;
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.white),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Colors.redAccent,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _handleRegistration() async {
    if (!_validateInputs()) return;

    setState(() => _isLoading = true);

    try {
      UserCredential userCredential = await _auth
          .createUserWithEmailAndPassword(
            email: _emailController.text.trim(),
            password: _passwordController.text.trim(),
          );

      String uid = userCredential.user!.uid;

      // Save Data based on Role
      await _db.collection('users').doc(uid).set({
        'fullName': _nameController.text.trim(),
        'icNumber': _icController.text.trim(),
        'role': _selectedRole, // <--- SAVES ROLE
        _selectedRole == "Student" ? 'matricNumber' : 'staffId': _idController
            .text
            .trim(),
        'email': _emailController.text.trim(),
        'phoneNumber': "+60${_phoneController.text.trim()}",
        'dob': _dobController.text.trim(),
        'createdAt': FieldValue.serverTimestamp(),
        'pin': null,
        'biometricsEnabled': false,
      });

      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const LockSelectionPage()),
        );
      }
    } on FirebaseAuthException catch (e) {
      _showError(e.message ?? "Registration failed");
    } finally {
      if (mounted) setState(() => _isLoading = false);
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
            icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: const [
                      Text(
                        "UniOne",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 40,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.2,
                        ),
                      ),
                      SizedBox(width: 15),
                      Icon(Icons.school, size: 60, color: Colors.white),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // --- ROLE SELECTOR ---
                  _buildRoleSelector(),
                  const SizedBox(height: 20),

                  GlassContainer(
                    borderRadius: 20,
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildLabel("Full Name"),
                          _buildInputContainer(
                            controller: _nameController,
                            hint: "Enter your full name",
                            icon: Icons.person_outline,
                          ),

                          _buildLabel("IC Number"),
                          _buildInputContainer(
                            controller: _icController,
                            hint: "e.g. 020101131234",
                            inputType: TextInputType.number,
                            icon: Icons.badge_outlined,
                          ),

                          // DYNAMIC ID FIELD (Matric vs Staff)
                          _buildLabel(
                            _selectedRole == "Student"
                                ? "Matric Number"
                                : "Staff ID",
                          ),
                          _buildInputContainer(
                            controller: _idController,
                            hint:
                                "Enter ${_selectedRole == "Student" ? 'matric' : 'staff'} number",
                            icon: Icons.confirmation_number_outlined,
                          ),

                          // DYNAMIC EMAIL HINT
                          _buildLabel(
                            _selectedRole == "Student"
                                ? "Siswa Email"
                                : "Staff Email",
                          ),
                          _buildInputContainer(
                            controller: _emailController,
                            hint: _selectedRole == "Student"
                                ? "matric@siswa.unimas.my"
                                : "name@unimas.my",
                            inputType: TextInputType.emailAddress,
                            icon: Icons.email_outlined,
                          ),

                          _buildLabel("Password"),
                          _buildInputContainer(
                            controller: _passwordController,
                            hint: "Min 6 characters",
                            icon: Icons.lock_outline,
                            isPassword: true,
                          ),

                          _buildLabel("Phone Number"),
                          _buildInputContainer(
                            controller: _phoneController,
                            hint: "123456789",
                            inputType: TextInputType.phone,
                            icon: Icons.phone_android_outlined,
                            prefixText: "+60 ",
                          ),

                          _buildLabel("Date of Birth"),
                          _buildInputContainer(
                            controller: _dobController,
                            hint: "Tap to select date",
                            icon: Icons.date_range,
                            isReadOnly: true,
                            onTap: () => _selectDate(context),
                          ),

                          const SizedBox(height: 30),

                          _buildSubmitButton(),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRoleSelector() {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: Colors.black26,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(children: [_roleTab("Student"), _roleTab("Staff")]),
    );
  }

  Widget _roleTab(String role) {
    bool isSelected = _selectedRole == role;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedRole = role),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? Colors.blueAccent : Colors.transparent,
            borderRadius: BorderRadius.circular(25),
          ),
          child: Center(
            child: Text(
              role,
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

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0, left: 4),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 16,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildSubmitButton() {
    return GlassContainer(
      borderRadius: 12,
      height: 55,
      width: double.infinity,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _isLoading ? null : _handleRegistration,
          borderRadius: BorderRadius.circular(12),
          child: Center(
            child: _isLoading
                ? const CircularProgressIndicator(color: Colors.white)
                : const Text(
                    "REGISTER",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      letterSpacing: 1.2,
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildInputContainer({
    required TextEditingController controller,
    String? hint,
    TextInputType inputType = TextInputType.text,
    IconData? icon,
    bool isPassword = false,
    String? prefixText,
    bool isReadOnly = false,
    VoidCallback? onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: TextField(
        controller: controller,
        keyboardType: inputType,
        obscureText: isPassword,
        readOnly: isReadOnly,
        onTap: onTap,
        style: const TextStyle(color: Colors.white, fontSize: 16),
        decoration: InputDecoration(
          filled: true,
          fillColor: Colors.black.withOpacity(0.3),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          prefixIcon: icon != null ? Icon(icon, color: Colors.white70) : null,
          prefixText: prefixText,
          prefixStyle: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
          hintText: hint,
          hintStyle: TextStyle(color: Colors.white.withOpacity(0.5)),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 16,
          ),
        ),
      ),
    );
  }
}
