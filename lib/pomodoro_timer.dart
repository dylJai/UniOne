import 'dart:async';
import 'package:flutter/material.dart';
// REMOVED: import 'widgets/bottom_nav_bar.dart';
import 'glass_container.dart';

class PomodoroTimerScreen extends StatefulWidget {
  const PomodoroTimerScreen({super.key});
  @override
  State<PomodoroTimerScreen> createState() => _PomodoroTimerScreenState();
}

class _PomodoroTimerScreenState extends State<PomodoroTimerScreen> {
  // Configuration
  static const int focusMinutes = 25;
  static const int shortBreakMinutes = 5;
  static const int longBreakMinutes = 15;

  // State
  int remainingSeconds = focusMinutes * 60;
  Timer? _timer;
  bool isRunning = false;
  String currentMode = 'Focus';
  DateTime? _endTime;

  double get progress =>
      1 - (remainingSeconds / (_getDurationForMode(currentMode) * 60));

  int _getDurationForMode(String mode) {
    switch (mode) {
      case 'Focus':
        return focusMinutes;
      case 'Short Break':
        return shortBreakMinutes;
      case 'Long Break':
        return longBreakMinutes;
      default:
        return focusMinutes;
    }
  }

  void startTimer() {
    if (_timer != null) return;
    _endTime = DateTime.now().add(Duration(seconds: remainingSeconds));
    setState(() => isRunning = true);

    _timer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
      setState(() {
        final now = DateTime.now();
        if (_endTime != null && now.isBefore(_endTime!)) {
          remainingSeconds = (_endTime!.difference(now).inMilliseconds / 1000.0)
              .ceil();
        } else {
          remainingSeconds = 0;
          stopTimer();
        }
      });
    });
  }

  void stopTimer() {
    _timer?.cancel();
    _timer = null;
    setState(() => isRunning = false);
  }

  void resetTimer() {
    stopTimer();
    setState(() => remainingSeconds = _getDurationForMode(currentMode) * 60);
  }

  void changeMode(String mode) {
    stopTimer();
    setState(() {
      currentMode = mode;
      remainingSeconds = _getDurationForMode(mode) * 60;
    });
  }

  String get timerString =>
      '${(remainingSeconds ~/ 60).toString().padLeft(2, '0')}:${(remainingSeconds % 60).toString().padLeft(2, '0')}';

  Color _getModeColor() => currentMode == 'Focus'
      ? Colors.orangeAccent
      : (currentMode == 'Short Break' ? Colors.greenAccent : Colors.blueAccent);

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent, // Glass Background
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildModeSelector(),
                  const SizedBox(height: 40),
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      GlassContainer(
                        borderRadius: 200,
                        height: 300,
                        width: 300,
                        child: Center(
                          child: SizedBox(
                            width: 250,
                            height: 250,
                            child: CircularProgressIndicator(
                              value: progress,
                              strokeWidth: 15,
                              backgroundColor: Colors.white10,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                _getModeColor(),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Text(
                        timerString,
                        style: const TextStyle(
                          fontSize: 50,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 50),
                  _buildControls(),
                ],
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
        IconButton(
          icon: const Icon(Icons.arrow_back, size: 30, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        const Text(
          "Focus Timer",
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const Icon(Icons.timer, size: 35, color: Colors.white),
      ],
    ),
  );

  Widget _buildModeSelector() => GlassContainer(
    borderRadius: 30,
    child: Padding(
      padding: const EdgeInsets.all(5),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: ['Focus', 'Short Break', 'Long Break'].map((mode) {
          bool isSelected = currentMode == mode;
          return GestureDetector(
            onTap: () => changeMode(mode),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                color: isSelected ? _getModeColor() : Colors.transparent,
                borderRadius: BorderRadius.circular(25),
              ),
              child: Text(
                mode,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: isSelected ? Colors.black : Colors.white54,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    ),
  );

  Widget _buildControls() => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      IconButton(
        icon: const Icon(Icons.refresh, size: 40, color: Colors.white54),
        onPressed: resetTimer,
      ),
      const SizedBox(width: 30),
      GestureDetector(
        onTap: isRunning ? stopTimer : startTimer,
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: _getModeColor(),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: _getModeColor().withOpacity(0.4),
                blurRadius: 10,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Icon(
            isRunning ? Icons.pause : Icons.play_arrow,
            size: 40,
            color: Colors.black,
          ),
        ),
      ),
      const SizedBox(width: 30),
      const IconButton(
        icon: Icon(Icons.settings, size: 40, color: Colors.white54),
        onPressed: null,
      ),
    ],
  );
}
