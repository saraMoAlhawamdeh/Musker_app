import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_application_3/UserModel.dart';
import 'package:flutter_application_3/models/task.dart';

class UserRepository {
  final FirebaseFirestore _firestore;

  UserRepository(this._firestore);

  Future<void> createUser(AppUser user) async {
    await _firestore.collection('users').doc(user.id).set(user.toMap());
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
}