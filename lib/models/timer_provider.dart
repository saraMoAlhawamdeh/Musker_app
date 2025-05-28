import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
// (Assuming this is near the top of your GroupTimerProvider.dart file)

  
class TimerProvider extends ChangeNotifier {
  int focusTime = 1500;
  int shortBreak = 300;
  int longBreak = 900;
  int intervals = 3;

  late int _remainingTime;
  late int _totalTime;
  Timer? _timer;
  bool _isRunning = false;
  bool _isInitialized = false;

  String _phase = "Focus";
  int _completedIntervals = 0;

  TimerProvider() {
    _loudData();
  }

  String get phase => _phase;
  bool get isRunning => _isRunning;
  bool get isInitialized => _isInitialized;
  double get progress => _isInitialized ? 1 - (_remainingTime / _totalTime) : 0;

  String get formattedTime {
    if (!_isInitialized) return "00\n00";
    int minutes = _remainingTime ~/ 60;
    int seconds = _remainingTime % 60;
    
    return "${minutes.toString().padLeft(2, '0')}\n${seconds.toString().padLeft(2, '0')}";
  }

  
  void startTimer() {
    if (_isRunning || !_isInitialized) return;
    _isRunning = true;
    _timer = Timer.periodic(Duration(seconds: 1), (_) {
      if (_remainingTime > 0) {
        _remainingTime--;
      } else {
        _handlePhaseSwitch();
        stopTimer();
      }
      _saveDate();
      notifyListeners();
    });
  }

  void stopTimer() {
    _timer?.cancel();
    _isRunning = false;
    _saveDate();
    notifyListeners();
  }

  void toggleTimer() {
    if (!_isInitialized) return;
    if (isRunning) {
      stopTimer();
    } else {
      startTimer();
    }
  }

  void _handlePhaseSwitch() {
    stopTimer();
    if (_phase == 'Focus') {
      _completedIntervals++;
      if (_completedIntervals % intervals == 0) {
        _setPhase("Long Break");
      } else {
        _setPhase("Short Break");
      }
    } else {
      _setPhase("Focus");
    }
    startTimer();
  }

  void _setPhase(String phaseName) {
    _phase = phaseName;
    switch (phaseName) {
      case 'Focus':
        _remainingTime = focusTime;
        _totalTime = focusTime;
        break;
      case 'Short Break':
        _remainingTime = shortBreak;
        _totalTime = shortBreak;
        break;
      case 'Long Break':
        _remainingTime = longBreak;
        _totalTime = longBreak;
        break;
    }
    _saveDate();
    notifyListeners();
  }

  void setFocusTimer(int seconds) {
    focusTime = seconds;
    if (_phase == 'Focus') _setPhase('Focus');
    _saveDate();
    notifyListeners();
  }

  void setShortBreak(int seconds) {
    shortBreak = seconds;
    if (_phase == 'Short Break') _setPhase('Short Break');
    _saveDate();
    notifyListeners();
  }

  void setLongBreak(int seconds) {
    longBreak = seconds;
    if (_phase == 'Long Break') _setPhase('Long Break');
    _saveDate();
    notifyListeners();
  }

  void setIntervals(int count) {
    intervals = count;
    _saveDate();
    notifyListeners();
  }

  void _saveDate() async {
    final prefs = await SharedPreferences.getInstance();
    prefs.setInt('focusTime', focusTime);
    prefs.setInt('shortBreak', shortBreak);
    prefs.setInt('longBreak', longBreak);
    prefs.setString('_phase', _phase);
    prefs.setInt('intervals', intervals);
    prefs.setInt('remainingTime', _remainingTime);
    prefs.setInt('totalTime', _totalTime);
  }

  Future<void> _loudData() async {
    final prefs = await SharedPreferences.getInstance();
    focusTime = prefs.getInt('focusTime') ?? 1500;
    shortBreak = prefs.getInt('shortBreak') ?? 300;
    longBreak = prefs.getInt('longBreak') ?? 900;
    _phase = prefs.getString('_phase') ?? 'Focus';
    intervals = prefs.getInt('intervals') ?? 4;
    _totalTime = prefs.getInt('totalTime') ?? focusTime;
    _remainingTime = prefs.getInt('remainingTime') ?? focusTime;
    _isInitialized = true;
  }
  
}
