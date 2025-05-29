import 'package:cloud_firestore/cloud_firestore.dart';

class GroupMessage {
  final String id; // Firestore document ID
  final String groupId;
  final String senderId;
  final String content;
  final Timestamp timestamp; // Changed to Timestamp for Firestore
  final String type;

  GroupMessage({
    required this.id,
    required this.groupId,
    required this.senderId,
    required this.content,
    required this.timestamp,
    this.type = 'text',
  });

  // Converts a GroupMessage instance to a Map for Firestore
  Map<String, dynamic> toMap() {
    return {
      'groupId': groupId,
      'senderId': senderId,
      'content': content,
      'timestamp': timestamp, // Already a Timestamp
      'type': type,
      // 'id' is not typically stored in the document data itself, as it's the document ID.
    };
  }

  // Creates a GroupMessage instance from a Firestore DocumentSnapshot
  factory GroupMessage.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return GroupMessage(
      id: doc.id, // Use the document's ID
      groupId: data['groupId'] ?? '',
      senderId: data['senderId'] ?? '',
      content: data['content'] ?? '',
      timestamp: data['timestamp'] ?? Timestamp.now(), // Provide a default or handle error
      type: data['type'] ?? 'text',
    );
  }
}