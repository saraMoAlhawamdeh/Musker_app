import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class Task {
  String id; // <-- new
  String? title;
  String? note;
  DateTime? date;
  TimeOfDay? sTime;
  TimeOfDay? eTime;
  bool done;

  Task({
    required this.id,
    this.title,
    this.note,
    this.date,
    this.sTime,
    this.eTime,
    this.done = false,
  });

  factory Task.fromFirestore(Map<String, dynamic> data, String id) {
    return Task(
      id: id,
      title: data['title'],
      note: data['note'],
      date: (data['date'] as Timestamp).toDate(),
      sTime: _timeOfDayFromMap(data['sTime']),
      eTime: _timeOfDayFromMap(data['eTime']),
      done: data['done'] ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'note': note,
      'date': date,
      'sTime': _timeOfDayToMap(sTime),
      'eTime': _timeOfDayToMap(eTime),
      'done': done,
    };
  }


  static TimeOfDay _timeOfDayFromMap(Map<String, dynamic>? map) {
    if (map == null) return TimeOfDay(hour: 0, minute: 0);
    return TimeOfDay(hour: map['hour'], minute: map['minute']);
  }

  static Map<String, dynamic>? _timeOfDayToMap(TimeOfDay? time) {
    if (time == null) return null;
    return {'hour': time.hour, 'minute': time.minute};
  }
}
