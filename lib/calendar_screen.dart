import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'task_provider.dart';
import 'glass_container.dart';
// REMOVED: import 'widgets/bottom_nav_bar.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});
  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime _viewDate = DateTime.now();
  int highlightedDay = DateTime.now().day;
  String filterPriority = 'All';

  final List<String> daysOfWeek = [
    'SUN',
    'MON',
    'TUE',
    'WED',
    'THU',
    'FRI',
    'SAT',
  ];
  final List<int> years = List.generate(11, (index) => 2020 + index);
  final List<String> months = [
    'JANUARY',
    'FEBRUARY',
    'MARCH',
    'APRIL',
    'MAY',
    'JUNE',
    'JULY',
    'AUGUST',
    'SEPTEMBER',
    'OCTOBER',
    'NOVEMBER',
    'DECEMBER',
  ];

  int get _daysInMonth =>
      DateUtils.getDaysInMonth(_viewDate.year, _viewDate.month);
  int get _firstDayOffset =>
      DateTime(_viewDate.year, _viewDate.month, 1).weekday % 7;

  @override
  Widget build(BuildContext context) {
    final taskData = Provider.of<TaskProvider>(context);

    DateTime selectedDateObj = DateTime(
      _viewDate.year,
      _viewDate.month,
      highlightedDay,
    );
    String selectedDayStr = DateFormat('dd MMM').format(selectedDateObj);

    int pendingTasks = taskData.calendarTasks
        .where(
          (t) =>
              t['date'].toString().contains(selectedDayStr) &&
              t['isCompleted'] != true,
        )
        .length;

    int pendingStudy = taskData.studyPlans
        .where(
          (t) =>
              t['date'].toString().contains(selectedDayStr) &&
              t['isCompleted'] != true,
        )
        .length;

    int totalLeft = pendingTasks + pendingStudy;

    return Scaffold(
      backgroundColor: Colors.transparent,

      // REMOVED: bottomNavigationBar: const BottomNavBar(currentIndex: 0),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: Colors.orangeAccent,
        icon: const Icon(Icons.add, color: Colors.black),
        label: const Text(
          "Add Event",
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
        ),
        onPressed: () => _showAddTaskDialog(context, taskData),
      ),

      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: [
                    _buildDateSelector(),
                    const SizedBox(height: 15),
                    _buildCalendarGrid(taskData),
                    const SizedBox(height: 25),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              "Timeline",
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              totalLeft == 0
                                  ? "All caught up!"
                                  : "$totalLeft tasks remaining",
                              style: TextStyle(
                                color: totalLeft == 0
                                    ? Colors.greenAccent
                                    : Colors.orangeAccent,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        Text(
                          DateFormat('dd MMM').format(selectedDateObj),
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 15),
                    _buildUnifiedTaskList(taskData),
                    const SizedBox(height: 80),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- REST OF THE HELPER METHODS REMAIN THE SAME ---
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
        const Text(
          "Smart Calendar",
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const Icon(Icons.calendar_month, size: 40, color: Colors.white),
      ],
    ),
  );

  Widget _buildDateSelector() => Column(
    children: [
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Theme(
            data: Theme.of(context).copyWith(canvasColor: Colors.grey[900]),
            child: DropdownButton<String>(
              value: months[_viewDate.month - 1],
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
              dropdownColor: Colors.black87,
              underline: const SizedBox(),
              iconEnabledColor: Colors.white,
              onChanged: (v) => setState(
                () => _viewDate = DateTime(
                  _viewDate.year,
                  months.indexOf(v!) + 1,
                ),
              ),
              items: months
                  .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                  .toList(),
            ),
          ),
          const SizedBox(width: 10),
          Theme(
            data: Theme.of(context).copyWith(canvasColor: Colors.grey[900]),
            child: DropdownButton<int>(
              value: _viewDate.year,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
              dropdownColor: Colors.black87,
              underline: const SizedBox(),
              iconEnabledColor: Colors.white,
              onChanged: (v) =>
                  setState(() => _viewDate = DateTime(v!, _viewDate.month)),
              items: years
                  .map((y) => DropdownMenuItem(value: y, child: Text("$y")))
                  .toList(),
            ),
          ),
        ],
      ),
      GestureDetector(
        onTap: () {
          setState(() {
            DateTime now = DateTime.now();
            _viewDate = DateTime(now.year, now.month);
            highlightedDay = now.day;
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.2),
            borderRadius: BorderRadius.circular(25),
          ),
          child: const Text(
            "JUMP TO TODAY",
            style: TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    ],
  );

  Widget _buildCalendarGrid(TaskProvider taskData) {
    int totalItems = _daysInMonth + _firstDayOffset;
    return GlassContainer(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: daysOfWeek
                  .map(
                    (d) => Text(
                      d,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Colors.white70,
                      ),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 10),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                mainAxisExtent: 50,
              ),
              itemCount: totalItems,
              itemBuilder: (context, index) {
                if (index < _firstDayOffset) return const SizedBox();
                int day = index - _firstDayOffset + 1;
                bool isSelected = day == highlightedDay;

                DateTime cellDate = DateTime(
                  _viewDate.year,
                  _viewDate.month,
                  day,
                );
                String dayString = DateFormat('dd MMM').format(cellDate);
                String weekDayStr = DateFormat(
                  'E',
                ).format(cellDate).toUpperCase();

                bool hasTask = taskData.calendarTasks.any(
                  (t) => t['date'].toString().contains(dayString),
                );
                bool hasStudy = taskData.studyPlans.any(
                  (t) => t['date'].toString().contains(dayString),
                );
                bool hasReminder = taskData.reminders.any((t) {
                  String rDate = t['date'].toString();
                  return rDate.contains("Everyday") ||
                      rDate.contains(weekDayStr);
                });

                List<Widget> dots = [];
                if (hasTask) dots.add(_buildDot(Colors.orangeAccent));
                if (hasStudy) dots.add(_buildDot(Colors.blueAccent));
                if (hasReminder) dots.add(_buildDot(Colors.purpleAccent));

                return GestureDetector(
                  onTap: () => setState(() => highlightedDay = day),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: isSelected ? Colors.white : Colors.transparent,
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            "$day",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                              color: isSelected ? Colors.black : Colors.white,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: dots,
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDot(Color color) => Container(
    margin: const EdgeInsets.symmetric(horizontal: 1),
    width: 4,
    height: 4,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );

  Widget _buildUnifiedTaskList(TaskProvider taskData) {
    DateTime selectedDateObj = DateTime(
      _viewDate.year,
      _viewDate.month,
      highlightedDay,
    );
    String selectedDayStr = DateFormat('dd MMM').format(selectedDateObj);
    String selectedWeekDay = DateFormat(
      'E',
    ).format(selectedDateObj).toUpperCase();

    final dailyTasks = taskData.calendarTasks
        .where((t) => t['date'].toString().contains(selectedDayStr))
        .toList();
    final dailyStudy = taskData.studyPlans
        .where((t) => t['date'].toString().contains(selectedDayStr))
        .toList();
    final dailyReminders = taskData.reminders.where((t) {
      String rDate = t['date'].toString();
      return rDate.contains("Everyday") || rDate.contains(selectedWeekDay);
    }).toList();

    if (dailyTasks.isEmpty && dailyStudy.isEmpty && dailyReminders.isEmpty) {
      return GlassContainer(
        height: 100,
        child: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.event_busy, color: Colors.white30, size: 40),
              SizedBox(height: 5),
              Text(
                "Nothing scheduled for this day.",
                style: TextStyle(color: Colors.white54),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        ...dailyTasks.map(
          (t) => _buildUniversalItem(
            t,
            Icons.check_circle,
            Colors.orangeAccent,
            "Task",
            () => taskData.toggleTaskStatus(taskData.calendarTasks.indexOf(t)),
            taskData,
            true,
          ),
        ),
        ...dailyStudy.map(
          (t) => _buildUniversalItem(
            t,
            Icons.menu_book,
            Colors.blueAccent,
            "Study",
            () => taskData.toggleStudyPlan(taskData.studyPlans.indexOf(t)),
            taskData,
            false,
          ),
        ),
        ...dailyReminders.map(
          (t) => _buildUniversalItem(
            t,
            Icons.alarm,
            Colors.purpleAccent,
            "Reminder",
            null,
            taskData,
            false,
          ),
        ),
      ],
    );
  }

  Widget _buildUniversalItem(
    Map<String, dynamic> item,
    IconData icon,
    Color color,
    String type,
    VoidCallback? onToggle,
    TaskProvider provider,
    bool isTask,
  ) {
    bool isDone = item['isCompleted'] ?? false;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GlassContainer(
        borderRadius: 15,
        child: ListTile(
          leading: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          title: Text(
            item['title'],
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              decoration: isDone ? TextDecoration.lineThrough : null,
              decorationColor: Colors.white,
            ),
          ),
          subtitle: Text(
            "$type • ${item['date']}",
            style: const TextStyle(color: Colors.white54, fontSize: 12),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (onToggle != null)
                IconButton(
                  icon: Icon(
                    isDone ? Icons.check_box : Icons.check_box_outline_blank,
                    color: Colors.white,
                  ),
                  onPressed: onToggle,
                ),
              if (isTask)
                IconButton(
                  icon: const Icon(
                    Icons.delete_outline,
                    color: Colors.redAccent,
                    size: 20,
                  ),
                  onPressed: () => provider.removeCalendarTask(
                    provider.calendarTasks.indexOf(item),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAddTaskDialog(BuildContext context, TaskProvider provider) {
    final TextEditingController taskController = TextEditingController();
    String selectedCategory = 'Medium';
    String selectedType = 'Task';
    DateTime taskDate = DateTime(
      _viewDate.year,
      _viewDate.month,
      highlightedDay,
    );
    TimeOfDay taskTime = TimeOfDay.now();

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: Colors.grey[900],
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text(
            "Add New Event",
            style: TextStyle(color: Colors.white),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: taskController,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    hintText: "What needs to be done?",
                    hintStyle: TextStyle(color: Colors.white54),
                    enabledBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: Colors.white24),
                    ),
                    focusedBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: Colors.orangeAccent),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  "Type",
                  style: TextStyle(color: Colors.white54, fontSize: 12),
                ),
                DropdownButton<String>(
                  value: selectedType,
                  dropdownColor: Colors.grey[800],
                  isExpanded: true,
                  underline: Container(height: 1, color: Colors.white24),
                  style: const TextStyle(color: Colors.white),
                  items: ['Task', 'Reminder']
                      .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                      .toList(),
                  onChanged: (v) => setDialogState(() => selectedType = v!),
                ),
                const SizedBox(height: 15),
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () async {
                          DateTime? picked = await showDatePicker(
                            context: context,
                            initialDate: taskDate,
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2030),
                            builder: (c, child) =>
                                Theme(data: ThemeData.dark(), child: child!),
                          );
                          if (picked != null)
                            setDialogState(() => taskDate = picked);
                        },
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              "Date",
                              style: TextStyle(
                                color: Colors.white54,
                                fontSize: 12,
                              ),
                            ),
                            Text(
                              DateFormat('dd MMM yyyy').format(taskDate),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () async {
                          TimeOfDay? picked = await showTimePicker(
                            context: context,
                            initialTime: taskTime,
                            builder: (c, child) =>
                                Theme(data: ThemeData.dark(), child: child!),
                          );
                          if (picked != null)
                            setDialogState(() => taskTime = picked);
                        },
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              "Time",
                              style: TextStyle(
                                color: Colors.white54,
                                fontSize: 12,
                              ),
                            ),
                            Text(
                              taskTime.format(context),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                if (selectedType == 'Task') ...[
                  const Text(
                    "Priority",
                    style: TextStyle(color: Colors.white54, fontSize: 12),
                  ),
                  DropdownButton<String>(
                    value: selectedCategory,
                    dropdownColor: Colors.grey[800],
                    isExpanded: true,
                    underline: Container(height: 1, color: Colors.white24),
                    style: const TextStyle(color: Colors.white),
                    items: ['High', 'Medium', 'Low']
                        .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                        .toList(),
                    onChanged: (v) =>
                        setDialogState(() => selectedCategory = v!),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                "CANCEL",
                style: TextStyle(color: Colors.white54),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: selectedType == 'Task'
                    ? Colors.orangeAccent
                    : Colors.purpleAccent,
              ),
              onPressed: () {
                if (taskController.text.isNotEmpty) {
                  final dateStr =
                      "${DateFormat('dd MMM').format(taskDate)} at ${taskTime.format(context)}";
                  if (selectedType == 'Task') {
                    provider.addCalendarTask(
                      taskController.text,
                      dateStr,
                      selectedCategory,
                    );
                  } else {
                    provider.addReminder(taskController.text, dateStr);
                  }
                  Navigator.pop(context);
                }
              },
              child: const Text(
                "SAVE",
                style: TextStyle(
                  color: Colors.black,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
