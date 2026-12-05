import 'package:flutter/material.dart';
import 'dart:math' as math;

class AppBackground extends StatefulWidget {
  final Widget child;
  const AppBackground({super.key, required this.child});

  @override
  State<AppBackground> createState() => _AppBackgroundState();
}

class _AppBackgroundState extends State<AppBackground>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    // Slower duration for a more relaxing, drifting effect
    _controller = AnimationController(
      duration: const Duration(seconds: 15),
      vsync: this,
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // A slightly lighter dark background so black parts of the logo aren't totally lost
      backgroundColor: const Color(0xFF121212),
      body: Stack(
        children: [
          // --- The Floating Animated Logos ---
          AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              return Stack(
                children: [
                  // Top-Right Floating Logo
                  Positioned(
                    top: -150 + (60 * _controller.value), // Movement logic
                    right: -150 + (40 * _controller.value),
                    child: Transform.rotate(
                      // Adds slow rotation as it moves
                      angle: 0.1 * math.sin(_controller.value * 2 * math.pi),
                      child: _floatingLogo(size: 400, opacity: 0.15),
                    ),
                  ),

                  // Bottom-Left Floating Logo
                  Positioned(
                    bottom: -180 + (50 * _controller.value), // Movement logic
                    left: -180 + (70 * _controller.value),
                    child: Transform.rotate(
                      // Adds slow rotation in opposite direction
                      angle: -0.15 * math.sin(_controller.value * 2 * math.pi),
                      child: _floatingLogo(size: 450, opacity: 0.1),
                    ),
                  ),
                ],
              );
            },
          ),

          // --- The Actual Page Content (Login, Register, etc.) ---
          // This ensures the logos stay BEHIND your glass content
          widget.child,
        ],
      ),
    );
  }

  // Helper widget for the logo image
  Widget _floatingLogo({required double size, required double opacity}) {
    return Opacity(
      opacity: opacity, // Keep them subtle so text is readable over them
      child: SizedBox(
        width: size,
        height: size,
        child: Image.network(
          // Using a reliable, high-res URL for the UNIMAS logo
          "https://upload.wikimedia.org/wikipedia/en/thumb/5/5d/Universiti_Malaysia_Sarawak_logo.svg/1200px-Universiti_Malaysia_Sarawak_logo.svg.png",
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) {
            // Fallback if internet is down, just a subtle icon
            return Icon(Icons.school, size: size, color: Colors.white10);
          },
        ),
      ),
    );
  }
}
