import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'task_provider.dart';
import 'glass_container.dart';
// REMOVED: import 'widgets/bottom_nav_bar.dart';

class RemindersScreen extends StatefulWidget {
  const RemindersScreen({super.key});

  @override
  State<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends State<RemindersScreen> {
  final TextEditingController _detailsController = TextEditingController();
  List<String> selectedDays = [];
  TimeOfDay selectedTime = const TimeOfDay(hour: 9, minute: 30);
  int? editingIndex;
  final List<String> weekDays = [
    'MON',
    'TUE',
    'WED',
    'THU',
    'FRI',
    'SAT',
    'SUN',
  ];

  @override
  Widget build(BuildContext context) {
    final taskData = Provider.of<TaskProvider>(context);

    return Scaffold(
      backgroundColor: Colors.transparent, // Glass Background
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Reminder List",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _buildReminderListView(taskData),
                    const SizedBox(height: 30),
                    Text(
                      editingIndex == null
                          ? "Set Personal Reminder"
                          : "Edit Personal Reminder",
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _buildInputPanel(taskData),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
            // REMOVED: const BottomNavBar(currentIndex: 0),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() => Padding(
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
          "Reminders",
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const Icon(Icons.notifications_active, size: 40, color: Colors.white),
      ],
    ),
  );

  Widget _buildReminderListView(TaskProvider data) => GlassContainer(
    child: Padding(
      padding: const EdgeInsets.all(15),
      child: data.reminders.isEmpty
          ? const Center(
              child: Text(
                "No reminders yet",
                style: TextStyle(color: Colors.white54),
              ),
            )
          : Column(
              children: data.reminders.asMap().entries.map((entry) {
                int index = entry.key;
                var reminder = entry.value;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.notifications_none_rounded,
                        size: 28,
                        color: Colors.white70,
                      ),
                      const SizedBox(width: 15),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              reminder['title'],
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                                color: Colors.white,
                              ),
                            ),
                            Text(
                              reminder['date'],
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.edit_outlined,
                          color: Colors.blueAccent,
                        ),
                        onPressed: () {
                          setState(() {
                            editingIndex = index;
                            _detailsController.text = reminder['title'];
                            String datePart = reminder['date'].split(" at ")[0];
                            if (datePart == "Everyday")
                              selectedDays = List.from(weekDays);
                            else
                              selectedDays = datePart.split(", ");
                          });
                        },
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.delete_outline,
                          color: Colors.redAccent,
                        ),
                        onPressed: () => data.deleteReminder(index),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
    ),
  );

  Widget _buildInputPanel(TaskProvider provider) => GlassContainer(
    child: Padding(
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Brief Details",
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
          ),
          const SizedBox(height: 5),
          TextField(
            controller: _detailsController,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              filled: true,
              fillColor: Colors.white.withOpacity(0.1),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 15),
          Row(
            children: [
              const Text(
                "Select Days",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  color: Colors.white,
                ),
              ),
              const Spacer(),
              _shortcutBtn(
                "Weekdays",
                () => setState(
                  () => selectedDays = ['MON', 'TUE', 'WED', 'THU', 'FRI'],
                ),
              ),
              const SizedBox(width: 8),
              _shortcutBtn(
                "All Days",
                () => setState(() => selectedDays = List.from(weekDays)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _buildDaySelector(),
          const SizedBox(height: 15),
          _buildTimePickerTrigger(),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              GestureDetector(
                onTap: () {
                  if (_detailsController.text.isNotEmpty &&
                      selectedDays.isNotEmpty) {
                    final timeStr = selectedTime.format(context);
                    final daysStr = selectedDays.length == 7
                        ? "Everyday"
                        : selectedDays.join(", ");
                    if (editingIndex != null)
                      provider.updateReminder(
                        editingIndex!,
                        _detailsController.text,
                        "$daysStr at $timeStr",
                      );
                    else
                      provider.addReminder(
                        _detailsController.text,
                        "$daysStr at $timeStr",
                      );
                    _resetInput();
                    FocusScope.of(context).unfocus();
                  }
                },
                child: Icon(
                  editingIndex == null ? Icons.check_circle : Icons.save,
                  size: 40,
                  color: Colors.greenAccent,
                ),
              ),
              const SizedBox(width: 15),
              GestureDetector(
                onTap: () => setState(() => _resetInput()),
                child: const Icon(
                  Icons.cancel,
                  size: 40,
                  color: Colors.redAccent,
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );

  void _resetInput() {
    _detailsController.clear();
    selectedDays = [];
    editingIndex = null;
  }

  Widget _shortcutBtn(String label, VoidCallback onTap) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.2),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
    ),
  );

  Widget _buildDaySelector() => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: weekDays.map((day) {
        bool isSel = selectedDays.contains(day);
        return GestureDetector(
          onTap: () => setState(() {
            if (isSel)
              selectedDays.remove(day);
            else
              selectedDays.add(day);
          }),
          child: Container(
            margin: const EdgeInsets.only(right: 8),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: isSel ? Colors.white : Colors.white.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              day,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 12,
                color: isSel ? Colors.black : Colors.white,
              ),
            ),
          ),
        );
      }).toList(),
    ),
  );

  Widget _buildTimePickerTrigger() => Row(
    children: [
      const Text(
        "Time:",
        style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
      ),
      const SizedBox(width: 10),
      GestureDetector(
        onTap: () async {
          final TimeOfDay? picked = await showTimePicker(
            context: context,
            initialTime: selectedTime,
          );
          if (picked != null) setState(() => selectedTime = picked);
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              Text(
                selectedTime.format(context),
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 5),
              const Icon(Icons.access_time, size: 18, color: Colors.white),
            ],
          ),
        ),
      ),
    ],
  );
}
