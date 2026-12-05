import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';
import 'package:flutter/services.dart'; // For PlatformException
import 'package:flutter/foundation.dart' show kIsWeb; // For Web Check
import 'package:firebase_auth/firebase_auth.dart'; // <--- ADDED IMPORT
import 'package:cloud_firestore/cloud_firestore.dart'; // <--- ADDED IMPORT
import 'login_page.dart';
import 'app_background.dart';
import 'glass_container.dart';

class LockSelectionPage extends StatefulWidget {
  const LockSelectionPage({super.key});
  @override
  State<LockSelectionPage> createState() => _LockSelectionPageState();
}

class _LockSelectionPageState extends State<LockSelectionPage> {
  String? _selectedOption;

  // Initialize the auth plugin
  final LocalAuthentication auth = LocalAuthentication();

  // --- BIOMETRIC LOGIC (FIXED FOR YOUR VERSION) ---
  Future<void> _handleBiometricAuth() async {
    // 1. Web Bypass: If on web, skip hardware check
    if (kIsWeb) {
      _showSnack(
        "Biometrics simulated on Web (Not supported natively)",
        Colors.blue,
      );
      await Future.delayed(const Duration(seconds: 1)); // Fake loading

      // --- WEB SIMULATION: SAVE TO FIREBASE ---
      User? user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .update({'biometricsEnabled': true, 'pin': null});
      }

      _showSnack("Biometric Setup Successful!", Colors.green);
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const LoginPage()),
        );
      }
      return;
    }

    // 2. Mobile Logic
    try {
      final bool canAuthenticateWithBiometrics = await auth.canCheckBiometrics;
      final bool canAuthenticate =
          canAuthenticateWithBiometrics || await auth.isDeviceSupported();

      if (!canAuthenticate) {
        _showSnack("Biometrics not supported on this device.", Colors.red);
        return;
      }

      // We are using the syntax compatible with your version (Version 2.x).
      final bool didAuthenticate = await auth.authenticate(
        localizedReason: 'Please scan your fingerprint or face to login',
      );

      if (didAuthenticate) {
        // --- FIREBASE UPDATE START ---
        // Save preference to database
        User? user = FirebaseAuth.instance.currentUser;
        if (user != null) {
          await FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .update({
                'biometricsEnabled': true,
                'pin': null, // Clear PIN if they switch to Bio
              });
        }
        // --- FIREBASE UPDATE END ---

        _showSnack("Biometric Setup Successful!", Colors.green);

        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const LoginPage()),
          );
        }
      } else {
        _showSnack("Authentication Canceled", Colors.orange);
      }
    } on PlatformException catch (e) {
      print(e);
      _showSnack("Error: ${e.message}", Colors.red);
    } catch (e) {
      _showSnack("Error: $e", Colors.red);
    }
  }

  void _showSnack(String msg, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(msg), backgroundColor: color));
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
                  const Text(
                    "Security",
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    "Choose your preferred locking mechanism",
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 16, color: Colors.white70),
                  ),
                  const SizedBox(height: 40),

                  GlassContainer(
                    borderRadius: 20,
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        children: [
                          _optionTile("PIN Lock", Icons.dialpad),
                          const SizedBox(height: 15),
                          _optionTile("Biometric", Icons.fingerprint),
                          const SizedBox(height: 40),

                          // --- NEXT BUTTON ---
                          _buildGlassButton(
                            text: "NEXT",
                            onTap: () {
                              if (_selectedOption == "PIN Lock") {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => const PinLockPage(),
                                  ),
                                );
                              } else if (_selectedOption == "Biometric") {
                                _handleBiometricAuth(); // Calls the fixed function
                              } else {
                                _showSnack(
                                  "Please select an option",
                                  Colors.red,
                                );
                              }
                            },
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

  Widget _optionTile(String title, IconData icon) {
    bool isSel = _selectedOption == title;
    return GestureDetector(
      onTap: () => setState(() => _selectedOption = title),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isSel
              ? Colors.black.withOpacity(0.5)
              : Colors.black.withOpacity(0.3),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: isSel ? Colors.blueAccent : Colors.transparent,
            width: 2,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 28,
              color: isSel ? Colors.blueAccent : Colors.white70,
            ),
            const SizedBox(width: 20),
            Text(
              title,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: isSel ? Colors.white : Colors.white70,
              ),
            ),
            const Spacer(),
            if (isSel) const Icon(Icons.check_circle, color: Colors.blueAccent),
          ],
        ),
      ),
    );
  }

  Widget _buildGlassButton({
    required String text,
    required VoidCallback onTap,
  }) {
    return GlassContainer(
      borderRadius: 12,
      height: 55,
      width: double.infinity,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Center(
            child: Text(
              text,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
                color: Colors.white,
                letterSpacing: 1.2,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ----------------------------------------------------
// PIN LOCK PAGE
// ----------------------------------------------------

class PinLockPage extends StatefulWidget {
  const PinLockPage({super.key});
  @override
  State<PinLockPage> createState() => _PinLockPageState();
}

class _PinLockPageState extends State<PinLockPage> {
  String _firstPin = "";
  bool _isConfirming = false;
  final List<TextEditingController> _controllers = List.generate(
    4,
    (index) => TextEditingController(),
  );
  final List<FocusNode> _focusNodes = List.generate(4, (index) => FocusNode());

  @override
  void dispose() {
    for (var c in _controllers) c.dispose();
    for (var f in _focusNodes) f.dispose();
    super.dispose();
  }

  void _onDigitEntered(int index, String value) {
    if (value.isNotEmpty) {
      if (index < 3)
        FocusScope.of(context).requestFocus(_focusNodes[index + 1]);
      else
        FocusScope.of(context).unfocus();
    } else if (index > 0)
      FocusScope.of(context).requestFocus(_focusNodes[index - 1]);
  }

  Future<void> _handleNextStep() async {
    String currentInput = _controllers.map((c) => c.text).join();

    if (currentInput.length < 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please enter all 4 digits")),
      );
      return;
    }

    if (!_isConfirming) {
      setState(() {
        _firstPin = currentInput;
        _isConfirming = true;
        for (var c in _controllers) c.clear();
      });
      FocusScope.of(context).requestFocus(_focusNodes[0]);
    } else {
      if (currentInput == _firstPin) {
        // --- FIREBASE UPDATE START ---
        try {
          User? user = FirebaseAuth.instance.currentUser;
          if (user != null) {
            await FirebaseFirestore.instance
                .collection('users')
                .doc(user.uid)
                .update({'pin': currentInput, 'biometricsEnabled': false});
          }
        } catch (e) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("Error saving PIN: $e"),
              backgroundColor: Colors.red,
            ),
          );
          return;
        }
        // --- FIREBASE UPDATE END ---

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("PIN Set Successfully!"),
            backgroundColor: Colors.green,
          ),
        );

        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const LoginPage()),
          );
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("PINs do not match. Try again."),
            backgroundColor: Colors.red,
          ),
        );
        setState(() {
          _isConfirming = false;
          _firstPin = "";
          for (var c in _controllers) c.clear();
        });
        FocusScope.of(context).requestFocus(_focusNodes[0]);
      }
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
                  Text(
                    _isConfirming ? "Confirm PIN" : "Set PIN",
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _isConfirming
                        ? "Please re-enter your PIN to confirm"
                        : "Enter a 4-digit PIN to secure your account",
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 16, color: Colors.white70),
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
                          const SizedBox(height: 40),
                          _buildGlassButton(
                            text: _isConfirming ? "CONFIRM" : "NEXT",
                            onTap: _handleNextStep,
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
      width: 60,
      height: 60,
      margin: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.3),
        borderRadius: BorderRadius.circular(15),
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
          fontSize: 30,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
        maxLength: 1,
        decoration: const InputDecoration(
          counterText: "",
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(vertical: 12),
        ),
        onChanged: (value) => _onDigitEntered(index, value),
      ),
    );
  }

  Widget _buildGlassButton({
    required String text,
    required VoidCallback onTap,
  }) {
    return GlassContainer(
      borderRadius: 12,
      height: 55,
      width: double.infinity,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Center(
            child: Text(
              text,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
                color: Colors.white,
                letterSpacing: 1.2,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
