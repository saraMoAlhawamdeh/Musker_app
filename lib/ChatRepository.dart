import 'package:cloud_firestore/cloud_firestore.dart' show FirebaseFirestore;
import 'package:flutter_application_3/models/ChatModel.dart';

class ChatRepository {
  final FirebaseFirestore _firestore;

  ChatRepository(this._firestore);

  Stream<List<GroupMessage>> getGroupMessages(String groupId) {
    return _firestore.collection('groups').doc(groupId)
      .collection('chats')
      .orderBy('timestamp', descending: true)
      .limit(100)
      .snapshots()
      .map((snapshot) => snapshot.docs
        .map((doc) => GroupMessage.fromFirestore(doc))
        .toList());
  }

  Future<void> sendMessage(GroupMessage message) async {
    await _firestore.collection('groups').doc(message.groupId)
      .collection('chats').add(message.toMap());
  }
}