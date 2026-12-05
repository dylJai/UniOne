import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:unione/study_planner_screen.dart';
import 'task_provider.dart';
import 'glass_container.dart';
// REMOVED: import 'widgets/bottom_nav_bar.dart';

class StudyPlanListScreen extends StatelessWidget {
  const StudyPlanListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final taskData = Provider.of<TaskProvider>(context);

    return Scaffold(
      backgroundColor: Colors.transparent,

      // REMOVED: bottomNavigationBar: const BottomNavBar(currentIndex: 0),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: Colors.blueAccent,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text(
          "Add Study Plan",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const StudyPlannerScreen()),
          );
        },
      ),

      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context),
            Expanded(
              child: taskData.studyPlans.isEmpty
                  ? const Center(
                      child: Text(
                        "No plans yet.",
                        style: TextStyle(
                          color: Colors.white54,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    )
                  : ListView.builder(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                      itemCount: taskData.studyPlans.length,
                      itemBuilder: (context, index) => _buildTaskCard(
                        context,
                        taskData.studyPlans[index],
                        index,
                        taskData,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) => Padding(
    padding: const EdgeInsets.all(20),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        CircleAvatar(
          backgroundColor: Colors.white.withOpacity(0.1),
          child: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        const Text(
          "My Study Plans",
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const Icon(Icons.school, size: 40, color: Colors.white),
      ],
    ),
  );

  Widget _buildTaskCard(
    BuildContext context,
    Map<String, dynamic> plan,
    int index,
    TaskProvider provider,
  ) {
    bool isDone = plan['isCompleted'] ?? false;
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: GlassContainer(
        borderRadius: 20,
        height: 90,
        child: Row(
          children: [
            Container(
              width: 8,
              decoration: BoxDecoration(
                color: isDone ? Colors.greenAccent : Colors.blueAccent,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(20),
                  bottomLeft: Radius.circular(20),
                ),
                boxShadow: [
                  BoxShadow(
                    color: (isDone ? Colors.green : Colors.blue).withOpacity(
                      0.5,
                    ),
                    blurRadius: 8,
                    spreadRadius: 1,
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      plan['title'],
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        decoration: isDone ? TextDecoration.lineThrough : null,
                        decorationColor: Colors.white,
                      ),
                    ),
                    Text(
                      plan['date'],
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
              onPressed: () => provider.deleteStudyPlan(index),
            ),
            IconButton(
              icon: Icon(
                isDone ? Icons.check_circle : Icons.check_circle_outline,
                color: isDone ? Colors.greenAccent : Colors.white70,
              ),
              onPressed: () => provider.toggleStudyPlan(index),
            ),
          ],
        ),
      ),
    );
  }
}
