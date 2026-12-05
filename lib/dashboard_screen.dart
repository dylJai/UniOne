import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'task_provider.dart';
import 'glass_container.dart';
import 'app_background.dart'; // Ensure this is imported for the background

// Tools
import 'calendar_screen.dart';
import 'study_plan_list_screen.dart';
import 'reminders_screen.dart';
import 'pomodoro_timer.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    // Fetch live data from Firebase via Provider when the screen loads
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<TaskProvider>(context, listen: false).fetchAllData();
    });
  }

  @override
  Widget build(BuildContext context) {
    final taskData = Provider.of<TaskProvider>(context);

    // Wrap in AppBackground so it matches your app's theme
    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(
                    20,
                    0,
                    20,
                    100,
                  ), // Padding for bottom
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Welcome back,",
                        style: TextStyle(fontSize: 18, color: Colors.white70),
                      ),
                      const Text(
                        "Student!",
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 25),

                      // --- SUMMARY CARDS (Live Data) ---
                      Row(
                        children: [
                          _buildSummaryCard(
                            "Pending Tasks",
                            "${taskData.calendarTasks.where((t) => !(t['isCompleted'] ?? false)).length}",
                            Colors.orangeAccent,
                          ),
                          const SizedBox(width: 15),
                          _buildSummaryCard(
                            "Study Plans",
                            "${taskData.studyPlans.length}",
                            Colors.blueAccent,
                          ),
                        ],
                      ),

                      const SizedBox(height: 30),
                      const Text(
                        "Productivity Suite",
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 15),

                      // --- PRODUCTIVITY GRID ---
                      GridView.count(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisCount: 2,
                        crossAxisSpacing: 15,
                        mainAxisSpacing: 15,
                        children: [
                          _buildToolTile(
                            context,
                            "Smart Calendar",
                            Icons.calendar_month,
                            const CalendarScreen(),
                          ),
                          _buildToolTile(
                            context,
                            "Study Planner",
                            Icons.menu_book,
                            const StudyPlanListScreen(),
                          ),
                          _buildToolTile(
                            context,
                            "Reminders",
                            Icons.notifications_active,
                            const RemindersScreen(),
                          ),
                          _buildToolTile(
                            context,
                            "Focus Timer",
                            Icons.timer,
                            const PomodoroTimerScreen(),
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
    );
  }

  // --- HEADER WITH WORKING BACK ARROW ---
  Widget _buildHeader() => Padding(
    padding: const EdgeInsets.all(20),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        GestureDetector(
          onTap: () => Navigator.pop(context), // <--- This returns to HomePage
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white10,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.arrow_back_ios_new,
              size: 22,
              color: Colors.white,
            ),
          ),
        ),
        const Icon(Icons.school, size: 30, color: Colors.white),
      ],
    ),
  );

  Widget _buildSummaryCard(String title, String count, Color color) => Expanded(
    child: GlassContainer(
      borderRadius: 20,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              count,
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              title,
              style: const TextStyle(fontSize: 12, color: Colors.white70),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _buildToolTile(
    BuildContext context,
    String title,
    IconData icon,
    Widget target,
  ) => GestureDetector(
    onTap: () => Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => target),
    ),
    child: GlassContainer(
      borderRadius: 25,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 38, color: Colors.white),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 13,
              color: Colors.white,
            ),
          ),
        ],
      ),
    ),
  );
}
