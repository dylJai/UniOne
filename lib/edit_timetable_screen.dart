import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'glass_container.dart';
import 'app_background.dart';

class EditTimetableScreen extends StatefulWidget {
  // These variables allow us to pass data from the Timetable screen
  final String? docId;
  final Map<String, dynamic>? initialData;

  const EditTimetableScreen({super.key, this.docId, this.initialData});

  @override
  State<EditTimetableScreen> createState() => _EditTimetableScreenState();
}

class _EditTimetableScreenState extends State<EditTimetableScreen> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();

  // Default values
  String _selectedDay = "MON";
  TimeOfDay _startTime = const TimeOfDay(hour: 9, minute: 0);
  TimeOfDay _endTime = const TimeOfDay(hour: 11, minute: 0);
  bool isRecurring = false;
  bool isReminderOn = false;
  bool _isUploading = false;

  final List<String> _days = ["MON", "TUE", "WED", "THU", "FRI", "SAT", "SUN"];

  @override
  void initState() {
    super.initState();
    // --- CHECK IF WE ARE EDITING ---
    if (widget.initialData != null) {
      final data = widget.initialData!;

      // Pre-fill the text fields
      _titleController.text = data['title'] ?? "";
      _locationController.text = data['location'] ?? "";
      _selectedDay = data['day'] ?? "MON";
      isRecurring = data['isRecurring'] ?? false;
      isReminderOn = data['isReminder'] ?? false;

      // Pre-fill the time
      if (data['startTime'] != null) _startTime = _parseTime(data['startTime']);
      if (data['endTime'] != null) _endTime = _parseTime(data['endTime']);
    }
  }

  // Helper to turn "09:00" string back into TimeOfDay
  TimeOfDay _parseTime(String timeStr) {
    try {
      final parts = timeStr.split(":");
      return TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
    } catch (e) {
      return const TimeOfDay(hour: 9, minute: 0);
    }
  }

  Future<void> _pickTime(bool isStart) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: isStart ? _startTime : _endTime,
    );
    if (picked != null) {
      setState(() {
        if (isStart)
          _startTime = picked;
        else
          _endTime = picked;
      });
    }
  }

  // --- SAVE OR UPDATE FUNCTION ---
  Future<void> _saveClass() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    setState(() => _isUploading = true);

    try {
      // Format time strings (e.g. "09:00")
      final String startStr =
          "${_startTime.hour.toString().padLeft(2, '0')}:${_startTime.minute.toString().padLeft(2, '0')}";
      final String endStr =
          "${_endTime.hour.toString().padLeft(2, '0')}:${_endTime.minute.toString().padLeft(2, '0')}";

      final Map<String, dynamic> data = {
        "title": _titleController.text,
        "location": _locationController.text,
        "day": _selectedDay,
        "startTime": startStr,
        "endTime": endStr,
        "timeRange": "$startStr-$endStr",
        "isRecurring": isRecurring,
        "isReminder": isReminderOn,
        "updatedAt": FieldValue.serverTimestamp(),
      };

      if (widget.docId != null) {
        // --- UPDATE EXISTING CLASS ---
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .collection('timetable')
            .doc(widget.docId) // Use the ID passed from the previous screen
            .update(data);

        if (mounted)
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text("Class updated!")));
      } else {
        // --- ADD NEW CLASS ---
        data["createdAt"] = FieldValue.serverTimestamp();
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .collection('timetable')
            .add(data);

        if (mounted)
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text("Class added!")));
      }

      if (mounted) Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error: $e")));
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  // --- DELETE FUNCTION ---
  Future<void> _deleteClass() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || widget.docId == null) return;

    setState(() => _isUploading = true);
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('timetable')
          .doc(widget.docId)
          .delete();

      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("Class deleted")));
        Navigator.pop(context);
      }
    } catch (e) {
      setState(() => _isUploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isEditing = widget.docId != null;

    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 24.0,
                vertical: 10.0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        icon: const Icon(
                          Icons.arrow_back,
                          color: Colors.white,
                          size: 30,
                        ),
                        onPressed: () => Navigator.pop(context),
                      ),
                      Text(
                        isEditing ? "Edit Class" : "Add Class",
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 20,
                          color: Colors.white,
                        ),
                      ),
                      const Icon(Icons.school, color: Colors.white, size: 35),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Day Dropdown
                  const Text(
                    "Day",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      color: Colors.white70,
                    ),
                  ),
                  GlassContainer(
                    borderRadius: 20,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _selectedDay,
                          dropdownColor: Colors.grey[900],
                          isExpanded: true,
                          style: const TextStyle(color: Colors.white),
                          items: _days
                              .map(
                                (d) =>
                                    DropdownMenuItem(value: d, child: Text(d)),
                              )
                              .toList(),
                          onChanged: (val) =>
                              setState(() => _selectedDay = val!),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 15),

                  // Inputs
                  const Text(
                    "Course Title",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      color: Colors.white70,
                    ),
                  ),
                  _buildGlassTextField(_titleController, "e.g. PBM2072"),
                  const SizedBox(height: 15),

                  const Text(
                    "Venue",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      color: Colors.white70,
                    ),
                  ),
                  _buildGlassTextField(_locationController, "e.g. Room 101"),
                  const SizedBox(height: 15),

                  // Time Pickers
                  const Text(
                    "Time",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      color: Colors.white70,
                    ),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => _pickTime(true),
                          child: _buildTimeBox(
                            "Start: ${_startTime.format(context)}",
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => _pickTime(false),
                          child: _buildTimeBox(
                            "End: ${_endTime.format(context)}",
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 30),

                  // Save Button
                  Center(
                    child: ElevatedButton(
                      onPressed: _isUploading ? null : _saveClass,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blueAccent,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 60,
                          vertical: 15,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                      child: _isUploading
                          ? const CircularProgressIndicator(color: Colors.white)
                          : Text(
                              isEditing ? "Update" : "Confirm",
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                    ),
                  ),

                  // Delete Button (Only if editing)
                  if (isEditing) ...[
                    const SizedBox(height: 15),
                    Center(
                      child: TextButton(
                        onPressed: _isUploading ? null : _deleteClass,
                        child: const Text(
                          "Delete Class",
                          style: TextStyle(color: Colors.redAccent),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 30),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGlassTextField(TextEditingController controller, String hint) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: Colors.white24),
      ),
      child: TextFormField(
        controller: controller,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          border: InputBorder.none,
          hintText: hint,
          hintStyle: const TextStyle(color: Colors.white30),
        ),
      ),
    );
  }

  Widget _buildTimeBox(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: Colors.white24),
      ),
      child: Center(
        child: Text(
          text,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
