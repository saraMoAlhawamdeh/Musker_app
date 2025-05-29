// تأكدي من استيراد SessionTask إذا كان في ملف منفصل
import 'package:flutter_application_3/sessionTaskModul.dart';

class ParticipantStatus {
  final String uid;
  final String name;
  String status; // مثال: 'active', 'completed_all_tasks', 'left'
  double progress; // نسبة إنجاز المهام (0.0 to 1.0)
  int points;
  List<SessionTask> tasks;
  bool playedRewardGame;

  ParticipantStatus({
    required this.uid,
    required this.name,
    this.status = 'joined',
    this.progress = 0.0,
    this.points = 0,
    this.tasks = const [],
    this.playedRewardGame = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name,
      'status': status,
      'progress': progress,
      'points': points,
      'tasks': tasks.map((task) => task.toMap()).toList(),
      'playedRewardGame': playedRewardGame,
    };
  }

  factory ParticipantStatus.fromMap(Map<String, dynamic> map) {
    return ParticipantStatus(
      uid: map['uid'] ?? '',
      name: map['name'] ?? 'Anonymous',
      status: map['status'] ?? 'joined',
      progress: (map['progress'] as num?)?.toDouble() ?? 0.0,
      points: (map['points'] as num?)?.toInt() ?? 0,
      tasks: (map['tasks'] as List<dynamic>?)
              ?.map((taskData) => SessionTask.fromMap(taskData as Map<String, dynamic>))
              .toList() ??
          [],
      playedRewardGame: map['playedRewardGame'] ?? false,
    );
  }
}