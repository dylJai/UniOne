import 'package:flutter/material.dart';
import '../dashboard_screen.dart';

class BottomNavBar extends StatelessWidget {
  final int currentIndex;

  const BottomNavBar({super.key, required this.currentIndex});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.6),
        border: Border(top: BorderSide(color: Colors.black.withOpacity(0.05))),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          IconButton(
            icon: Icon(
              Icons.home_filled,
              color: currentIndex == 0 ? Colors.black87 : Colors.black45,
            ),
            onPressed: () {},
          ),
          GestureDetector(
            onTap: () => Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (context) => const DashboardScreen()),
              (route) => false,
            ),
            child: const Icon(
              Icons.grid_view_rounded,
              size: 32,
              color: Colors.black87,
            ),
          ),
          IconButton(
            icon: Icon(
              Icons.person_rounded,
              color: currentIndex == 2 ? Colors.black87 : Colors.black45,
            ),
            onPressed: () {},
          ),
        ],
      ),
    );
  }
}
