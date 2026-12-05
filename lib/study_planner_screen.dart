import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'task_provider.dart';
import 'app_background.dart'; // Ensure this is imported
import 'glass_container.dart'; // Ensure this is imported

class StudyPlannerScreen extends StatefulWidget {
  final int? editIndex;
  final Map<String, dynamic>? initialData;
  const StudyPlannerScreen({super.key, this.editIndex, this.initialData});

  @override
  State<StudyPlannerScreen> createState() => _StudyPlannerScreenState();
}

class _StudyPlannerScreenState extends State<StudyPlannerScreen> {
  String selectedCategory = 'Personalized';
  DateTime selectedDate = DateTime.now();
  TimeOfDay selectedTime = const TimeOfDay(hour: 9, minute: 30);
  String selectedPeriod = 'am';
  String selectedReminderType = 'Before';

  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descController = TextEditingController();
  final TextEditingController _courseController = TextEditingController();
  final TextEditingController _remHourController = TextEditingController(
    text: "00",
  );
  final TextEditingController _remMinController = TextEditingController(
    text: "30",
  );

  @override
  void initState() {
    super.initState();
    if (widget.initialData != null) {
      _titleController.text = widget.initialData!['title'].split(": ").last;
      if (widget.initialData!['title'].contains(": ")) {
        _courseController.text = widget.initialData!['title'].split(": ").first;
      }
    }
  }

  void _saveTask() {
    if (_titleController.text.isEmpty) return;

    final String fullTitle = _courseController.text.isEmpty
        ? _titleController.text
        : "${_courseController.text}: ${_titleController.text}";

    final String formattedDate =
        "${DateFormat('dd MMM').format(selectedDate)} @ ${selectedTime.format(context)}";

    final provider = Provider.of<TaskProvider>(context, listen: false);

    if (widget.editIndex != null) {
      provider.updateStudyPlan(widget.editIndex!, fullTitle, formattedDate);
    } else {
      provider.addStudyPlan(fullTitle, formattedDate);
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent, // Match other screens
        body: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    children: [
                      const SizedBox(height: 10),
                      _buildTaskInfoSection(),
                      const SizedBox(height: 20),
                      _buildDueDateSection(),
                      const SizedBox(height: 20),
                      _buildReminderSection(),
                      const SizedBox(height: 30),
                      _buildLargeAddButton(),
                      const SizedBox(height: 40),
                    ],
                  ),
                ),
              ),
              // REMOVED: BottomNavBar
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() => Padding(
    padding: const EdgeInsets.all(16),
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
        Text(
          widget.editIndex != null ? "Edit Plan" : "Study Planner",
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const Icon(Icons.school, size: 40, color: Colors.white),
      ],
    ),
  );

  Widget _buildTaskInfoSection() => GlassContainer(
    borderRadius: 25,
    child: Padding(
      padding: const EdgeInsets.all(18.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label("Task Title"),
          _inputField(_titleController, "e.g, Complete Lab Report"),
          const SizedBox(height: 15),
          _label("Description"),
          _inputField(_descController, "View explanation video from eLEAP"),
          const SizedBox(height: 15),
          _label("Category"),
          _buildCategorySegment(),
          const SizedBox(height: 15),
          _label("Course"),
          _inputField(_courseController, "Course Code"),
        ],
      ),
    ),
  );

  Widget _buildDueDateSection() => GlassContainer(
    borderRadius: 25,
    child: Padding(
      padding: const EdgeInsets.all(18.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label("Due Date"),
          GestureDetector(
            onTap: () async {
              DateTime? picked = await showDatePicker(
                context: context,
                initialDate: selectedDate,
                firstDate: DateTime.now(),
                lastDate: DateTime(2030),
                builder: (context, child) =>
                    Theme(data: ThemeData.dark(), child: child!),
              );
              if (picked != null) setState(() => selectedDate = picked);
            },
            child: Row(
              children: [
                _dropdownBox(selectedDate.day.toString()),
                const SizedBox(width: 5),
                _dropdownBox(DateFormat('MMMM').format(selectedDate)),
                const SizedBox(width: 5),
                _dropdownBox(selectedDate.year.toString()),
              ],
            ),
          ),
          const SizedBox(height: 15),
          _label("Due Time"),
          Row(
            children: [
              GestureDetector(
                onTap: () async {
                  TimeOfDay? picked = await showTimePicker(
                    context: context,
                    initialTime: selectedTime,
                    builder: (context, child) =>
                        Theme(data: ThemeData.dark(), child: child!),
                  );
                  if (picked != null) setState(() => selectedTime = picked);
                },
                child: _inputFieldSmall(
                  "${selectedTime.hourOfPeriod}:${selectedTime.minute.toString().padLeft(2, '0')}",
                ),
              ),
              const SizedBox(width: 10),
              _buildToggleGroup(
                ["am", "pm"],
                selectedPeriod,
                (val) => setState(() => selectedPeriod = val),
              ),
            ],
          ),
        ],
      ),
    ),
  );

  Widget _buildReminderSection() => GlassContainer(
    borderRadius: 25,
    child: Padding(
      padding: const EdgeInsets.all(18.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label("Reminder"),
          Row(
            children: [
              _buildReminderTimeBox(_remHourController),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 6),
                child: Text(
                  ":",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                    color: Colors.white,
                  ),
                ),
              ),
              _buildReminderTimeBox(_remMinController),
              const SizedBox(width: 15),
              const Text(
                "min/hr",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          _buildToggleGroup(
            ["Before", "After"],
            selectedReminderType,
            (val) => setState(() => selectedReminderType = val),
          ),
        ],
      ),
    ),
  );

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8, left: 4),
    child: Text(
      text,
      style: const TextStyle(
        fontWeight: FontWeight.bold,
        fontSize: 16,
        color: Colors.white,
      ),
    ),
  );

  Widget _inputField(TextEditingController controller, String hint) =>
      Container(
        height: 45,
        padding: const EdgeInsets.symmetric(horizontal: 15),
        decoration: BoxDecoration(
          color: Colors.white12,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: Colors.white24),
        ),
        child: TextField(
          controller: controller,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: hint,
            border: InputBorder.none,
            hintStyle: const TextStyle(color: Colors.white38, fontSize: 13),
          ),
        ),
      );

  Widget _dropdownBox(String t) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      color: Colors.white12,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: Colors.white24),
    ),
    child: Row(
      children: [
        Text(
          t,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const Icon(Icons.arrow_drop_down, color: Colors.white),
      ],
    ),
  );

  Widget _inputFieldSmall(String v) => Container(
    width: 85,
    height: 45,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: Colors.white12,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: Colors.white24),
    ),
    child: Text(
      v,
      style: const TextStyle(
        fontWeight: FontWeight.bold,
        fontSize: 16,
        color: Colors.white,
      ),
    ),
  );

  Widget _buildReminderTimeBox(TextEditingController controller) => Container(
    width: 65,
    height: 45,
    decoration: BoxDecoration(
      color: Colors.white12,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: Colors.white24),
    ),
    child: TextField(
      controller: controller,
      textAlign: TextAlign.center,
      keyboardType: TextInputType.number,
      style: const TextStyle(
        fontWeight: FontWeight.bold,
        fontSize: 18,
        color: Colors.white,
      ),
      decoration: const InputDecoration(
        border: InputBorder.none,
        contentPadding: EdgeInsets.zero,
      ),
    ),
  );

  Widget _buildCategorySegment() {
    final List<String> cats = ['Personalized', 'Assignments', 'Revision'];
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white10,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        children: cats.map((cat) {
          bool isSel = selectedCategory == cat;
          return Expanded(
            child: GestureDetector(
              onTap: () => setState(() => selectedCategory = cat),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 10),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isSel
                      ? Colors.blueAccent.withOpacity(0.5)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  cat,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: isSel ? Colors.white : Colors.white54,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildToggleGroup(
    List<String> opts,
    String current,
    Function(String) onSelect,
  ) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: Colors.white10,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: opts
          .map(
            (o) => GestureDetector(
              onTap: () => onSelect(o),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  vertical: 8,
                  horizontal: 15,
                ),
                decoration: BoxDecoration(
                  color: o == current
                      ? Colors.blueAccent.withOpacity(0.5)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  o,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          )
          .toList(),
    ),
  );

  Widget _buildLargeAddButton() => GestureDetector(
    onTap: _saveTask,
    child: Container(
      width: 70,
      height: 70,
      decoration: BoxDecoration(
        color: Colors.blueAccent,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.blueAccent.withOpacity(0.4),
            blurRadius: 15,
            spreadRadius: 2,
          ),
        ],
      ),
      child: const Icon(Icons.check, size: 35, color: Colors.white),
    ),
  );
}
