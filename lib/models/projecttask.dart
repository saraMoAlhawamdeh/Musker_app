import 'package:cloud_firestore/cloud_firestore.dart';

class ProjectTask {
  String name;
  DateTime dueDate;
  bool done;

  ProjectTask(this.name, this.dueDate, {this.done = false});

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'dueDate': dueDate,
      'done': done,
    };
  }

  factory ProjectTask.fromMap(Map<String, dynamic> map) {
    return ProjectTask(
      map['name'],
      (map['dueDate'] as Timestamp).toDate(),
      done: map['done'] ?? false,
    );
  }
}
