import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class TaskProvider with ChangeNotifier {
  // --- LOCAL LISTS (Synced with Firebase) ---
  List<Map<String, dynamic>> _calendarTasks = [];
  List<Map<String, dynamic>> _reminders = [];
  List<Map<String, dynamic>> _studyPlans = [];

  // --- GETTERS ---
  List<Map<String, dynamic>> get calendarTasks => _calendarTasks;
  List<Map<String, dynamic>> get reminders => _reminders;
  List<Map<String, dynamic>> get studyPlans => _studyPlans;

  // Header Summary Logic
  int get overdueCount =>
      _calendarTasks.where((task) => task['isCompleted'] == false).length;

  // --- 🔄 INITIALIZATION (LOAD DATA) ---
  Future<void> fetchAllData() async {
    User? user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      // 1. Fetch Calendar Tasks
      var tasksSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('calendar_tasks')
          .get();

      _calendarTasks = tasksSnapshot.docs.map((doc) {
        var data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();

      // 2. Fetch Study Plans
      var plansSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('study_plans')
          .get();

      _studyPlans = plansSnapshot.docs.map((doc) {
        var data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();

      // 3. Fetch Reminders
      var remindersSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('reminders')
          .get();

      _reminders = remindersSnapshot.docs.map((doc) {
        var data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();

      notifyListeners();
    } catch (e) {
      print("Error fetching data: $e");
    }
  }

  // --- 📅 SMART CALENDAR METHODS ---

  Future<void> addCalendarTask(
    String title,
    String date,
    String category,
  ) async {
    User? user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final newTask = {
      'title': title,
      'date': date,
      'isCompleted': false,
      'category': category,
      'timestamp': FieldValue.serverTimestamp(),
    };

    DocumentReference docRef = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('calendar_tasks')
        .add(newTask);

    newTask['id'] = docRef.id;
    _calendarTasks.add(newTask);
    notifyListeners();
  }

  Color getCategoryColor(String category) {
    switch (category) {
      case 'High':
        return Colors.redAccent;
      case 'Medium':
        return Colors.orangeAccent;
      case 'Low':
        return Colors.greenAccent;
      default:
        return Colors.blueGrey;
    }
  }

  Future<void> toggleTaskStatus(int index) async {
    User? user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    bool newStatus = !(_calendarTasks[index]['isCompleted'] ?? false);
    _calendarTasks[index]['isCompleted'] = newStatus;
    notifyListeners();

    String taskId = _calendarTasks[index]['id'];
    await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('calendar_tasks')
        .doc(taskId)
        .update({'isCompleted': newStatus});
  }

  Future<void> removeCalendarTask(int index) async {
    User? user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    String taskId = _calendarTasks[index]['id'];
    _calendarTasks.removeAt(index);
    notifyListeners();

    await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('calendar_tasks')
        .doc(taskId)
        .delete();
  }

  // --- 📚 STUDY PLANNER METHODS ---

  Future<void> addStudyPlan(String title, String date) async {
    User? user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final newPlan = {'title': title, 'date': date, 'isCompleted': false};

    DocumentReference docRef = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('study_plans')
        .add(newPlan);

    newPlan['id'] = docRef.id;
    _studyPlans.add(newPlan);
    notifyListeners();
  }

  Future<void> deleteStudyPlan(int index) async {
    User? user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    String planId = _studyPlans[index]['id'];
    _studyPlans.removeAt(index);
    notifyListeners();

    await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('study_plans')
        .doc(planId)
        .delete();
  }

  // --- 🆕 PASTE THIS RIGHT HERE ---
  Future<void> toggleStudyPlan(int index) async {
    User? user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    // 1. Toggle locally
    bool newStatus = !(_studyPlans[index]['isCompleted'] ?? false);
    _studyPlans[index]['isCompleted'] = newStatus;
    notifyListeners();

    // 2. Update Firebase
    String planId = _studyPlans[index]['id'];
    await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('study_plans')
        .doc(planId)
        .update({'isCompleted': newStatus});
  }

  // --- 🔔 REMINDER METHODS ---

  Future<void> addReminder(String title, String date) async {
    User? user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final newReminder = {'title': title, 'date': date, 'isCompleted': false};

    DocumentReference docRef = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('reminders')
        .add(newReminder);

    newReminder['id'] = docRef.id;
    _reminders.add(newReminder);
    notifyListeners();
  }

  Future<void> updateReminder(
    int index,
    String newTitle,
    String newDate,
  ) async {
    User? user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    String docId = _reminders[index]['id'];

    // Update Local
    _reminders[index]['title'] = newTitle;
    _reminders[index]['date'] = newDate;
    notifyListeners();

    // Update Firebase
    await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('reminders')
        .doc(docId)
        .update({'title': newTitle, 'date': newDate});
  }

  Future<void> deleteReminder(int index) async {
    User? user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    String reminderId = _reminders[index]['id'];
    _reminders.removeAt(index);
    notifyListeners();

    await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('reminders')
        .doc(reminderId)
        .delete();
  }

  // --- 🆕 ADD THIS NEW FUNCTION ---
  Future<void> updateStudyPlan(
    int index,
    String newTitle,
    String newDate,
  ) async {
    User? user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    // 1. Get the Firebase ID
    String docId = _studyPlans[index]['id'];

    // 2. Update Local List (Instant UI Refresh)
    _studyPlans[index]['title'] = newTitle;
    _studyPlans[index]['date'] = newDate;
    notifyListeners();

    // 3. Update Firebase (Save Forever)
    await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('study_plans')
        .doc(docId)
        .update({'title': newTitle, 'date': newDate});
  }
}
