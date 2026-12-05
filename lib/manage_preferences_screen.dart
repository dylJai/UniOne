import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'glass_container.dart'; // <--- Your Glass Component
import 'app_background.dart'; // <--- Your Background

class ManagePreferencesScreen extends StatefulWidget {
  const ManagePreferencesScreen({super.key});

  @override
  State<ManagePreferencesScreen> createState() =>
      _ManagePreferencesScreenState();
}

class _ManagePreferencesScreenState extends State<ManagePreferencesScreen> {
  final User? user = FirebaseAuth.instance.currentUser;
  bool _isLoading = false;

  // Display Options
  String _sortBy = 'Date';

  // Visibility Settings
  bool _academicAchievements = true;
  bool _courseworkProjects = false;
  bool _competition = true;
  bool _volunteerism = true;

  // Notification Preferences
  bool _newAchievementAdded = true;
  bool _progressMilestoneReached = true;
  bool _newDocumentUploaded = false;

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  // --- LOAD FROM FIREBASE ---
  Future<void> _loadPreferences() async {
    if (user == null) return;
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user!.uid)
          .collection('settings')
          .doc('preferences')
          .get();

      if (doc.exists) {
        final data = doc.data()!;
        setState(() {
          _sortBy = data['sortBy'] ?? 'Date';
          _academicAchievements = data['academicAchievements'] ?? true;
          _courseworkProjects = data['courseworkProjects'] ?? false;
          _competition = data['competition'] ?? true;
          _volunteerism = data['volunteerism'] ?? true;
          _newAchievementAdded = data['notifyAchievement'] ?? true;
          _progressMilestoneReached = data['notifyMilestone'] ?? true;
          _newDocumentUploaded = data['notifyDocument'] ?? false;
        });
      }
    } catch (e) {
      print("Error loading settings: $e");
    }
  }

  // --- SAVE TO FIREBASE ---
  Future<void> _savePreferences() async {
    if (user == null) return;
    setState(() => _isLoading = true);

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user!.uid)
          .collection('settings')
          .doc('preferences')
          .set({
            'sortBy': _sortBy,
            'academicAchievements': _academicAchievements,
            'courseworkProjects': _courseworkProjects,
            'competition': _competition,
            'volunteerism': _volunteerism,
            'notifyAchievement': _newAchievementAdded,
            'notifyMilestone': _progressMilestoneReached,
            'notifyDocument': _newDocumentUploaded,
            'lastUpdated': FieldValue.serverTimestamp(),
          });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Preferences saved successfully!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error saving: $e')));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Column(
            children: [
              // --- 1. GLASS HEADER ---
              _buildHeader(context),

              // --- 2. SCROLLABLE SETTINGS ---
              Expanded(
                child: SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: Column(
                      children: [
                        const SizedBox(height: 20),

                        // Display Options
                        _buildSectionTitle("Display Options"),
                        _buildDisplayOptionsCard(),
                        const SizedBox(height: 20),

                        // Visibility Settings
                        _buildSectionTitle("Visibility Settings"),
                        _buildVisibilitySettingsCard(),
                        const SizedBox(height: 20),

                        // Notifications
                        _buildSectionTitle("Notification Preferences"),
                        _buildNotificationPreferencesCard(),
                        const SizedBox(height: 30),

                        // Save Button
                        _buildSaveButton(),

                        const SizedBox(height: 50),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 45,
              height: 45,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.15),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white30),
              ),
              child: const Icon(Icons.arrow_back, color: Colors.white),
            ),
          ),
          const Text(
            'Manage Preferences',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(width: 45), // Placeholder for balance
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10, left: 5),
        child: Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildDisplayOptionsCard() {
    return GlassContainer(
      borderRadius: 20,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Sort Achievements By:',
              style: TextStyle(color: Colors.white70, fontSize: 14),
            ),
            const SizedBox(height: 15),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildRadioOption('Date'),
                _buildRadioOption('Category'),
                _buildRadioOption('Type'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRadioOption(String label) {
    final isSelected = _sortBy == label;
    return GestureDetector(
      onTap: () => setState(() => _sortBy = label),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? Colors.blueAccent : Colors.white.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? Colors.blueAccent : Colors.white24,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: Colors.white,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }

  Widget _buildVisibilitySettingsCard() {
    return GlassContainer(
      borderRadius: 20,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            _buildSwitchRow(
              'Academic Achievements',
              _academicAchievements,
              (val) => setState(() => _academicAchievements = val),
            ),
            const SizedBox(height: 10),
            _buildSwitchRow(
              'Coursework Projects',
              _courseworkProjects,
              (val) => setState(() => _courseworkProjects = val),
            ),
            const SizedBox(height: 10),
            _buildSwitchRow(
              'Competitions',
              _competition,
              (val) => setState(() => _competition = val),
            ),
            const SizedBox(height: 10),
            _buildSwitchRow(
              'Volunteerism',
              _volunteerism,
              (val) => setState(() => _volunteerism = val),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotificationPreferencesCard() {
    return GlassContainer(
      borderRadius: 20,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            _buildSwitchRow(
              'New achievement added',
              _newAchievementAdded,
              (val) => setState(() => _newAchievementAdded = val),
            ),
            const SizedBox(height: 10),
            _buildSwitchRow(
              'Milestone reached',
              _progressMilestoneReached,
              (val) => setState(() => _progressMilestoneReached = val),
            ),
            const SizedBox(height: 10),
            _buildSwitchRow(
              'Document uploaded',
              _newDocumentUploaded,
              (val) => setState(() => _newDocumentUploaded = val),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSwitchRow(String label, bool value, Function(bool) onChanged) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(color: Colors.white, fontSize: 14),
          ),
        ),
        Switch(
          value: value,
          onChanged: onChanged,
          activeColor: Colors.blueAccent,
          activeTrackColor: Colors.blueAccent.withOpacity(0.4),
          inactiveThumbColor: Colors.grey,
          inactiveTrackColor: Colors.white.withOpacity(0.1),
        ),
      ],
    );
  }

  Widget _buildSaveButton() {
    return GestureDetector(
      onTap: _isLoading ? null : _savePreferences,
      child: Container(
        height: 50,
        width: 200,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(25),
          gradient: const LinearGradient(
            colors: [Colors.blueAccent, Colors.lightBlueAccent],
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.blueAccent.withOpacity(0.4),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Center(
          child: _isLoading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                )
              : const Text(
                  'Save Changes',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
        ),
      ),
    );
  }
}
