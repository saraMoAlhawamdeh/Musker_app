import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_application_3/Groups/GroupTask.dart';
import 'package:flutter_application_3/sessionTaskModul.dart'; // تأكدي من المسار

class GroupSession {
  final String id;
  final String groupId;
  final String createdBy;
  final Timestamp startedAt;
  final Timestamp? endedAt;
  final String status;
  final Duration? initialDuration;

  GroupSession({
    required this.id,
    required this.groupId,
    required this.createdBy,
    required this.startedAt,
    this.endedAt,
    this.status = 'active',
    this.initialDuration,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'groupId': groupId,
      'createdBy': createdBy,
      'startedAt': startedAt,
      'endedAt': endedAt,
      'status': status,
      'initialDurationSeconds': initialDuration?.inSeconds,
    };
  }

  factory GroupSession.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    int? durationSeconds = (data['initialDurationSeconds'] as num?)?.toInt();
    return GroupSession(
      id: doc.id,
      groupId: data['groupId'] ?? '',
      createdBy: data['createdBy'] ?? '',
      startedAt: data['startedAt'] ?? Timestamp.now(),
      endedAt: data['endedAt'],
      status: data['status'] ?? 'active',
      initialDuration: durationSeconds != null && durationSeconds > 0
          ? Duration(seconds: durationSeconds)
          : null,
    );
  }

  GroupSession copyWith({
    String? id,
    String? groupId,
    String? createdBy,
    Timestamp? startedAt,
    Timestamp? endedAt, // انتبهي أن endedAt يمكن أن يكون null
    String? status,
    Duration? initialDuration, // انتبهي أن initialDuration يمكن أن يكون null
  }) {
    return GroupSession(
      id: id ?? this.id,
      groupId: groupId ?? this.groupId,
      createdBy: createdBy ?? this.createdBy,
      startedAt: startedAt ?? this.startedAt,
      endedAt: endedAt ?? this.endedAt, // إذا كان المعامل null، استخدم القيمة الحالية
      status: status ?? this.status,
      initialDuration: initialDuration ?? this.initialDuration, // إذا كان المعامل null، استخدم القيمة الحالية
    );
  }
}

// ... باقي كلاس SessionParticipant كما هو ...
class SessionParticipant {
  final String userId;
  final String sessionId;
  final String name;
  List<SessionTask> tasks;
  String status;
  double progress;
  bool playedRewardGame;

  SessionParticipant({
    required this.userId,
    required this.sessionId,
    required this.name,
    this.tasks = const [],
    this.status = 'joined',
    this.progress = 0.0,
    this.playedRewardGame = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'sessionId': sessionId,
      'name': name,
      'tasks': tasks.map((task) => task.toMap()).toList(),
      'status': status,
      'progress': progress,
      'playedRewardGame': playedRewardGame,
    };
  }

  factory SessionParticipant.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return SessionParticipant(
      userId: doc.id,
      sessionId: data['sessionId'] ?? '',
      name: data['name'] ?? 'Anonymous',
      tasks: (data['tasks'] as List<dynamic>?)
              ?.map((taskData) => SessionTask.fromMap(taskData as Map<String, dynamic>))
              .toList() ??
          [],
      status: data['status'] ?? 'joined',
      progress: (data['progress'] as num?)?.toDouble() ?? 0.0,
      playedRewardGame: data['playedRewardGame'] ?? false,
    );
  }
}