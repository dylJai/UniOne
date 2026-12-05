import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'app_background.dart';
import 'glass_container.dart';
import 'home_page.dart'; // Ensure this matches your dashboard file name

class SecurityVerificationPage extends StatefulWidget {
  // We accept the real data passed from the Login Page
  final String? correctPin;
  final bool isBioEnabled;

  const SecurityVerificationPage({
    super.key,
    this.correctPin,
    this.isBioEnabled = false,
  });

  @override
  State<SecurityVerificationPage> createState() =>
      _SecurityVerificationPageState();
}

class _SecurityVerificationPageState extends State<SecurityVerificationPage> {
  final LocalAuthentication auth = LocalAuthentication();
  // Controllers for the 4 PIN boxes
  final List<TextEditingController> _controllers = List.generate(
    4,
    (index) => TextEditingController(),
  );
  final List<FocusNode> _focusNodes = List.generate(4, (index) => FocusNode());

  @override
  void initState() {
    super.initState();
    // Only verify biometrics if the user actually enabled it in the database
    if (widget.isBioEnabled) {
      _handleBiometricAuth();
    }
  }

  @override
  void dispose() {
    for (var c in _controllers) c.dispose();
    for (var f in _focusNodes) f.dispose();
    super.dispose();
  }

  // --- BIOMETRIC CHECK (MATCHING YOUR LOCK SELECTION PAGE) ---
  Future<void> _handleBiometricAuth() async {
    // 1. Web Bypass
    if (kIsWeb) {
      await Future.delayed(const Duration(milliseconds: 500));
      _navigateToDashboard();
      return;
    }

    try {
      // 2. Check Availability
      final bool canCheck =
          await auth.canCheckBiometrics || await auth.isDeviceSupported();

      if (!canCheck) {
        // If device doesn't support it, just return (user has to use PIN)
        return;
      }

      // 3. Authenticate (EXACTLY LIKE YOUR LOCK SELECTION PAGE)
      // We removed 'stickyAuth' and 'options' to prevent errors.
      final bool didAuthenticate = await auth.authenticate(
        localizedReason: 'Verify identity to access Dashboard',
      );

      if (didAuthenticate) {
        _navigateToDashboard();
      }
    } catch (e) {
      print("Biometric Error: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Biometric Error: $e"),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // --- PIN CHECK ---
  void _onDigitEntered(int index, String value) {
    if (value.isNotEmpty) {
      if (index < 3) {
        FocusScope.of(context).requestFocus(_focusNodes[index + 1]);
      } else {
        FocusScope.of(context).unfocus();
        _checkPin(); // Auto-check when 4th digit is entered
      }
    } else if (index > 0) {
      FocusScope.of(context).requestFocus(_focusNodes[index - 1]);
    }
  }

  void _checkPin() {
    String enteredPin = _controllers.map((c) => c.text).join();

    // THE CRITICAL CHECK: Compare Input vs Database PIN
    if (enteredPin == widget.correctPin) {
      _navigateToDashboard();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Incorrect PIN"),
          backgroundColor: Colors.red,
        ),
      );
      // Clear inputs to let them try again
      for (var c in _controllers) c.clear();
      FocusScope.of(context).requestFocus(_focusNodes[0]);
    }
  }

  void _navigateToDashboard() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => const HomePage(),
      ), // Your Dashboard
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  const Icon(Icons.lock_person, size: 80, color: Colors.white),
                  const SizedBox(height: 20),
                  const Text(
                    "Identity Verification",
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    "Enter your security PIN to continue",
                    style: TextStyle(fontSize: 16, color: Colors.white70),
                  ),
                  const SizedBox(height: 40),

                  GlassContainer(
                    borderRadius: 20,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 40,
                        horizontal: 20,
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(
                              4,
                              (index) => _buildPinBox(index),
                            ),
                          ),
                          const SizedBox(height: 30),

                          // Only show fingerprint button if enabled
                          if (widget.isBioEnabled)
                            Column(
                              children: [
                                IconButton(
                                  onPressed: _handleBiometricAuth,
                                  icon: const Icon(
                                    Icons.fingerprint,
                                    size: 50,
                                    color: Colors.blueAccent,
                                  ),
                                ),
                                const Text(
                                  "Tap for Biometrics",
                                  style: TextStyle(
                                    color: Colors.white54,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPinBox(int index) {
    return Container(
      width: 50,
      height: 50,
      margin: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white24),
      ),
      child: TextField(
        controller: _controllers[index],
        focusNode: _focusNodes[index],
        textAlign: TextAlign.center,
        obscureText: true,
        obscuringCharacter: '●',
        keyboardType: TextInputType.number,
        style: const TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
        maxLength: 1,
        decoration: const InputDecoration(
          counterText: "",
          border: InputBorder.none,
        ),
        onChanged: (value) => _onDigitEntered(index, value),
      ),
    );
  }
}
