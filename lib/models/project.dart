import 'package:cloud_firestore/cloud_firestore.dart';
import 'projecttask.dart';

class Project {
  String id; // 🔹 معرف الوثيقة في Firestore
  String title;
  String description;
  DateTime dueDate;
  List<ProjectTask> tasks;

  Project({
    required this.id,
    required this.title,
    required this.description,
    required this.dueDate,
    this.tasks = const [],
  });

  double get progress {
    if (tasks.isEmpty) return 0;
    int doneCount = tasks.where((task) => task.done).length;
    return (doneCount / tasks.length) * 100;
  }

  void addTask(ProjectTask task) {
    tasks.add(task);
  }

  void updateTaskStatus(int index, bool status) {
    if (index >= 0 && index < tasks.length) {
      tasks[index].done = status;
    }
  }

  String getFormattedDescription() {
    return description.isNotEmpty ? description : "No description available.";
  }

  /// ✅ لتحويل المشروع إلى خريطة لتخزينه في Firestore (بدون id)
  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'description': description,
      'dueDate': Timestamp.fromDate(dueDate),
      'tasks': tasks.map((task) => task.toMap()).toList(),
    };
  }

  /// ✅ لإنشاء كائن Project من Firestore مع id
  factory Project.fromFirestore(String id, Map<String, dynamic> data) {
    return Project(
      id: id,
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      dueDate: (data['dueDate'] as Timestamp).toDate(),
      tasks: data['tasks'] != null
          ? (data['tasks'] as List)
              .map((e) => ProjectTask.fromMap(e as Map<String, dynamic>))
              .toList()
          : [],
    );
  }
}
