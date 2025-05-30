import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_application_3/UserModel.dart';
import 'package:flutter_application_3/models/task.dart';

class UserRepository {
  final FirebaseFirestore _firestore;

  UserRepository(this._firestore);

  Future<void> createUser(AppUser user) async {
    await _firestore.collection('users').doc(user.id).set(user.toMap());
  }
  Stream<int> getUserProjectsCountStream(String userId) {
    if (userId.isEmpty) {
      return Stream.value(0);
    }
    return _firestore
        .collection('users') // اسم مجموعة المشاريع
        .doc(userId)
        .collection('projects') // البحث عن المشاريع التي يكون المستخدم عضوًا فيها
        .snapshots()
        .map((snapshot) => snapshot.docs.length); // إرجاع عددها
  }
  Stream<AppUser> getUser(String userId) {
    return _firestore.collection('users').doc(userId)
      .snapshots()
      .map((doc) => AppUser.fromFirestore(doc));
  }

  Future<void> addUserTask(String userId, Task task) async {
    await _firestore.collection('users').doc(userId)
      .collection('tasks').add(task.toMap());
  }
  // In UserRepository.dart (أضيفي هذه الدالة)

Stream<int> getDoneTasksCountStream(String userId) {
  return _firestore
      .collection('users')
      .doc(userId)
      .collection('tasks') // افترضي أن هذا هو اسم المجموعة الفرعية للمهام
      .where('done', isEqualTo: true) // فلترة المهام التي isDone فيها true
      .snapshots()
      .map((snapshot) => snapshot.docs.length); // إرجاع عدد المستندات (المهام المنجزة)
}

}