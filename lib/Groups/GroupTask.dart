// lib/Groups/GroupTask.dart
class GroupTask {
  String title; // عنوان المهمة
  bool isDone; // هل تم إنجاز المهمة؟

  GroupTask({required this.title, this.isDone = false});

  // دالة لتحويل كائن GroupTask إلى Map<String, dynamic>
  // هذا ضروري لتخزين الكائن في Firestore، حيث لا يدعم Firestore تخزين الكائنات مباشرة.
  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'isDone': isDone,
    };
  }

  // دالة مصنع (factory constructor) لإنشاء كائن GroupTask من Map<String, dynamic>
  // هذا يستخدم عند قراءة البيانات من Firestore وتحويلها مرة أخرى إلى كائنات GroupTask.
  factory GroupTask.fromMap(Map<String, dynamic> map) {
    return GroupTask(
      title: map['title'] ?? '', // إذا كان 'title' غير موجود، استخدم سلسلة فارغة
      isDone: map['isDone'] ?? false, // إذا كان 'isDone' غير موجود، استخدم false
    );
  }
}