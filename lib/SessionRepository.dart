import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_application_3/models/SessionGroup.dart';
import 'package:flutter_application_3/sessionTaskModul.dart'; // تأكدي أن هذا هو SessionGroup المحدث

class SessionRepository {
  final FirebaseFirestore _firestore;

  SessionRepository(this._firestore);

  Future<String> startSession({
    required String groupId,
    required String userId,
    required Duration duration,
  }) async {
    print(
      "SessionRepo: startSession - groupId: $groupId, duration: ${duration.inSeconds}s",
    );
    final sessionRef =
        _firestore
            .collection('groups')
            .doc(groupId)
            .collection('sessions')
            .doc();

    final sessionData = GroupSession(
      id: sessionRef.id,
      groupId: groupId,
      createdBy: userId,
      startedAt: Timestamp.now(),
      status: 'active',
      initialDuration: duration,
    );
    await sessionRef.set(sessionData.toMap());
    return sessionRef.id;
  }


  Future<String?> getActiveSessionId(String groupId) async {
    print("SessionRepo: Checking for active session in group: $groupId");
    if (groupId.isEmpty) {
      print("SessionRepo: getActiveSessionId - Received empty groupId.");
      return null;
    }

    try {
      final querySnapshot =
          await _firestore
              .collection('groups')
              .doc(groupId)
              .collection('sessions')
              .where(
                'status',
                isEqualTo: 'active',
              ) // ابحث عن الجلسات النشطة فقط
              .limit(1) // يكفي العثور على واحدة فقط
              .get();

      if (querySnapshot.docs.isNotEmpty) {
        final activeSessionId = querySnapshot.docs.first.id;
        print(
          "SessionRepo: Found active session $activeSessionId in group $groupId.",
        );
        return activeSessionId;
      } else {
        print("SessionRepo: No active session found in group $groupId.");
        return null;
      }
    } catch (e) {
      print("SessionRepo: Error checking for active session: $e");
      return null; // أو يمكنك رمي الخطأ إذا أردتِ معالجته بشكل مختلف
    }
  }

  Future<GroupSession?> getFullActiveSessionObject(String groupId) async {
    if (groupId.isEmpty) return null;
    final querySnapshot =
        await _firestore
            .collection('groups')
            .doc(groupId)
            .collection('sessions')
            .where('status', isEqualTo: 'active')
            .limit(1)
            .get();

    if (querySnapshot.docs.isNotEmpty) {
      final doc = querySnapshot.docs.first;
      return GroupSession.fromFirestore(
        doc,
      ); // تأكدي أن fromFirestore معرفة بشكل صحيح
    }
    return null;
  }

  Stream<GroupSession?> getSessionStream(String groupId, String sessionId) {
    print(
      "SessionRepo: getSessionStream for groupId: $groupId, sessionId: $sessionId",
    );
    return _firestore
        .collection('groups')
        .doc(groupId)
        .collection('sessions')
        .doc(sessionId)
        .snapshots()
        .map((doc) => doc.exists ? GroupSession.fromFirestore(doc) : null);
  }

  Stream<List<SessionParticipant>> getParticipantsStream({
    required String groupId,
    required String sessionId,
  }) {
    print(
      "SessionRepo: getParticipantsStream for groupId: $groupId, sessionId: $sessionId",
    );
    return _firestore
        .collection('groups')
        .doc(groupId)
        .collection('sessions')
        .doc(sessionId)
        .collection('participants')
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs
                  .map((doc) => SessionParticipant.fromFirestore(doc))
                  .toList(),
        );
  }

  Future<void> joinSession({
    required String groupId,
    required String sessionId,
    required String userId, // هذا هو ID المستخدم
    required String username,
    required List<SessionTask> tasks,
  }) async {
    print(
      "SessionRepo: User $userId ($username) joining session $sessionId in group $groupId",
    );
    final participantRef = _firestore
        .collection('groups')
        .doc(groupId)
        .collection('sessions')
        .doc(sessionId)
        .collection('participants')
        .doc(userId); // <-- هنا! يتم استخدام userId كمعرف للمستند

    final participantData = SessionParticipant(
      userId: userId, // يمكن إضافته كحقل أيضاً إذا أردتِ، لكن المعرف هو الأساس
      sessionId: sessionId,
      name: username,
      tasks: tasks,
      status: 'joined',
      progress: 0.0,
      playedRewardGame: false,
    );
    // تأكدي أن SessionParticipant.toMap() لا تضيف حقل userId إذا كان هو معرف المستند
    await participantRef.set(participantData.toMap());
    print("SessionRepo: Participant data set at path: ${participantRef.path}");
  }

  Future<void> updateParticipantStatus({
    required String groupId,
    required String sessionId,
    required String userId,
    required String status,
  }) async {
    print(
      "SessionRepo: Updating participant $userId status to $status in session $sessionId",
    );
    final participantRef = _firestore
        .collection('groups')
        .doc(groupId)
        .collection('sessions')
        .doc(sessionId)
        .collection('participants')
        .doc(userId);
    await participantRef.update({'status': status});
  }

  Future<void> endSession({
    required String groupId,
    required String sessionId,
  }) async {
    print("SessionRepo: Ending session $sessionId in group $groupId");
    final sessionRef = _firestore
        .collection('groups')
        .doc(groupId)
        .collection('sessions')
        .doc(sessionId);
    await sessionRef.update({
      'status': 'completed',
      'endedAt': Timestamp.now(),
    });
  }

  Future<void> updateTaskStatus({
    required String groupId,
    required String sessionId,
    required String userId,
    required SessionTask task,
    required bool isCompleted,
  }) async {
    print(
      "SessionRepo: Updating task ${task.id} for user $userId in session $sessionId to $isCompleted",
    );
    final participantRef = _firestore
        .collection('groups')
        .doc(groupId)
        .collection('sessions')
        .doc(sessionId)
        .collection('participants')
        .doc(userId);

    final doc = await participantRef.get();
    if (doc.exists) {
      List<dynamic> tasksData =
          (doc.data() as Map<String, dynamic>)['tasks'] ?? [];
      List<SessionTask> currentTasks =
          tasksData
              .map((t) => SessionTask.fromMap(t as Map<String, dynamic>))
              .toList();

      int taskIndex = currentTasks.indexWhere((t) => t.id == task.id);
      if (taskIndex != -1) {
        currentTasks[taskIndex].isDone = isCompleted; // تحديث المهمة المحددة
        // حساب التقدم الجديد
        double newProgress = 0.0;
        if (currentTasks.isNotEmpty) {
          final completedCount = currentTasks.where((t) => t.isDone).length;
          newProgress = completedCount / currentTasks.length;
        }
        await participantRef.update({
          'tasks': currentTasks.map((t) => t.toMap()).toList(),
          'progress': newProgress,
        });
      }
    }
  }

  Future<void> updateParticipantPlayedReward({
    required String groupId,
    required String sessionId,
    required String userId,
    required bool played,
  }) async {
    print(
      "SessionRepo: Updating playedRewardGame for $userId in session $sessionId to $played",
    );
    final participantRef = _firestore
        .collection('groups')
        .doc(groupId)
        .collection('sessions')
        .doc(sessionId)
        .collection('participants')
        .doc(userId);
    await participantRef.update({'playedRewardGame': played});
  }

  Future<void> clearTasksForSession(String groupId, String sessionId) async {
    print(
      "SessionRepo: Clearing tasks for session $sessionId in group $groupId",
    );
    final participantsSnapshot =
        await _firestore
            .collection('groups')
            .doc(groupId)
            .collection('sessions')
            .doc(sessionId)
            .collection('participants')
            .get();

    final batch = _firestore.batch();
    for (var doc in participantsSnapshot.docs) {
      batch.update(doc.reference, {
        'tasks': [],
        'progress': 0.0,
      }); // مسح المهام وتصفير التقدم
    }
    await batch.commit();
  }
}
