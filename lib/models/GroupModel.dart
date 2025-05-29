// In a file named group_model.dart (e.g., models/group_model.dart)
import 'package:cloud_firestore/cloud_firestore.dart';

// Represents the main group document stored in 'groups/{groupId}'
class Group {
  final String id; // Firestore document ID
  final String name;
  final String description;
  final String createdBy; // User ID of the creator
  final Timestamp createdAt;
  final String? groupCode; // Optional: for joining via a simple code

  Group({
    required this.id,
    required this.name,
    required this.description,
    required this.createdBy,
    required this.createdAt,
    this.groupCode,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'description': description,
      'createdBy': createdBy,
      'createdAt': createdAt,
      'groupCode': groupCode,
      // id is not stored in the map, it's the document's ID
    };
  }

  factory Group.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return Group(
      id: doc.id,
      name: data['name'] ?? '',
      description: data['description'] ?? '',
      createdBy: data['createdBy'] ?? '',
      createdAt: data['createdAt'] ?? Timestamp.now(),
      groupCode: data['groupCode'],
    );
  }
}

// Represents a member document stored in 'groups/{groupId}/members/{userId}'
class GroupMember {
  final String userId; // This will be the document ID for the member
  final String name; // Display name of the user
  final String? photoUrl; // Optional photo URL of the user
  final int points;
  final bool isAdmin;
  final Timestamp joinDate;

  GroupMember({
    required this.userId,
    required this.name,
    this.photoUrl,
    this.points = 0,
    required this.isAdmin,
    required this.joinDate,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'photoUrl': photoUrl,
      'points': points,
      'isAdmin': isAdmin,
      'joinDate': joinDate,
      // userId is not stored in the map, it's the document's ID
    };
  }

  factory GroupMember.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return GroupMember(
      userId: doc.id,
      name: data['name'] ?? 'Unknown User',
      photoUrl: data['photoUrl'],
      points: (data['points'] as num?)?.toInt() ?? 0,
      isAdmin: data['isAdmin'] ?? false,
      joinDate: data['joinDate'] ?? Timestamp.now(),
    );
  }
}

// Represents a reference to a group stored in 'users/{userId}/groups/{groupId}'
class UserGroupReference {
  final String groupId;
  final String groupName; // For quick display
  final Timestamp joinedAt;

  UserGroupReference({
    required this.groupId,
    required this.groupName,
    required this.joinedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'groupId': groupId,
      'groupName': groupName,
      'joinedAt': joinedAt,
    };
  }

  factory UserGroupReference.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return UserGroupReference(
      // Assuming the doc.id for UserGroupReference is the groupId itself.
      // If not, and groupId is a field, adjust accordingly.
      // For consistency with the structure, let's assume doc.id is the groupId.
      groupId: doc.id, // Or data['groupId'] if stored as a field
      groupName: data['groupName'] ?? 'Unnamed Group',
      joinedAt: data['joinedAt'] ?? Timestamp.now(),
    );
  }
}