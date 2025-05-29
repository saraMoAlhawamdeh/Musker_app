class SessionTask {
  String id; // معرّف فريد للمهمة، يمكن أن يكون مفيداً
  String title;
  bool isDone;

  SessionTask({
    required this.id,
    required this.title,
    this.isDone = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'isDone': isDone,
    };
  }

  factory SessionTask.fromMap(Map<String, dynamic> map) {
    return SessionTask(
      id: map['id'] ?? DateTime.now().millisecondsSinceEpoch.toString(), // ID افتراضي
      title: map['title'] ?? 'Untitled Task',
      isDone: map['isDone'] ?? false,
    );
  }


  SessionTask copyWith({
    String? id,
    String? title,
    bool? isDone,
  }) {
    return SessionTask(
      id: id ?? this.id,
      title: title ?? this.title,
      isDone: isDone ?? this.isDone,
    );
  }
}