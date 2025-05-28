// lib/models/GroupTimerProvider.dart
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_application_3/Groups/GroupTask.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ParticipantStatus {
  final String uid;
  final String name;
  final String status;
  double progress;
  int points;
  List<GroupTask> tasks;
  // إضافة حقل جديد لتتبع ما إذا كان المشارك قد لعب لعبة المكافأة لهذه الجلسة
  bool playedRewardGame;

  ParticipantStatus({
    required this.uid,
    required this.name,
    required this.status,
    required this.progress,
    required this.points,
    required this.tasks,
    this.playedRewardGame = false, // القيمة الافتراضية
  });


  factory ParticipantStatus.fromMap(Map<String, dynamic> map, String uid) {
    return ParticipantStatus(
      uid: uid,
      name: map['name'] ?? 'Unknown',
      status: map['status'] ?? 'N/A',
      progress: (map['progress'] as num?)?.toDouble() ?? 0.0,
      points: map['points'] ?? 0,
      tasks: (map['tasks'] as List<dynamic>?)
              ?.map((taskMap) => GroupTask.fromMap(taskMap))
              .toList() ??
          [],
      playedRewardGame: map['playedRewardGame'] ?? false, // قراءة قيمة playedRewardGame
    );
  }
}

class GroupTimerProvider with ChangeNotifier {
  Timer? _timer;
  DateTime? startTime;
  DateTime? _endTime;
  Duration _remainingTime = Duration.zero;
  bool started = false;
  int focusDuration = 1;

  List<ParticipantStatus> _participants = [];
  List<ParticipantStatus> get participants => _participants;

  StreamSubscription? _usersSubscription;
  String? _currentGroupCode;

   void clearAllParticipantsTasks() {
    for (var participant in participants) {
      participant.tasks.clear();
    }
  }
  int get FocusDuration => focusDuration;

  set FocusDuration(int value) {
    focusDuration = value;
    notifyListeners(); // If this is part of a ChangeNotifier
  }
 void setFocusDuration(int duration) {
  focusDuration = duration;
  notifyListeners(); // لتحديث المستمعين إذا لزم
}



  double calculateTaskCompletionPercentage(ParticipantStatus participant) {
    if (participant.tasks.isEmpty) {
      return 0.0;
    }
    final completedTasks = participant.tasks.where((task) => task.isDone).length;
    return completedTasks / participant.tasks.length;
  }

  List<String> get qualifiedParticipantUidsForRewardGame {
    return _participants
        .where((p) =>
            calculateTaskCompletionPercentage(p) >= 0.5 && !p.playedRewardGame)
        .map((p) => p.uid)
        .toList();
  }

  Future<void> markParticipantAsPlayedRewardGame(String uid, int pointsToAdd, dynamic participant) async {
  final participantIndex = participants.indexWhere((p) => p.uid == uid);
  if (participantIndex != -1) {
    participants[participantIndex].playedRewardGame = true;
    participants[participantIndex].points += pointsToAdd;

    notifyListeners();

    if (_currentGroupCode != null) {
      await FirebaseFirestore.instance
    .collection('group')
    .doc(_currentGroupCode)
    .collection('users')
    .doc(uid)
    .update({
      'points': participants[participantIndex].points,
      'playedRewardGame': true,
    });
    }
  }
}

  void initializeGroupSessionListeners(String groupCode) {
    if (_currentGroupCode == groupCode) return;

    _currentGroupCode = groupCode;
    _usersSubscription?.cancel();

    _usersSubscription = FirebaseFirestore.instance
        .collection('group')
        .doc(groupCode)
        .collection('users')
        .snapshots()
        .listen((querySnapshot) {
      _participants = querySnapshot.docs.map((doc) {
        // نمرر doc.id (الـ UID) إلى ParticipantStatus.fromMap
        return ParticipantStatus.fromMap(doc.data(), doc.id);
      }).toList();
      notifyListeners();
    });

    syncWithFirestore(groupCode);
  }

  Future<void> addTaskToParticipant({
    required String participantUid,
    required GroupTask task,
  }) async {
    if (_currentGroupCode == null) return;

    try {
      await FirebaseFirestore.instance
          .collection('group')
          .doc(_currentGroupCode)
          .collection('users')
          .doc(participantUid)
          .update({
        'tasks': FieldValue.arrayUnion([task.toMap()]),
      });
    } catch (e) {
      print("Error adding task to Firestore: $e");
    }
  }

  Future<void> removeTaskFromParticipant({
    required String participantUid,
    required GroupTask task,
  }) async {
    if (_currentGroupCode == null) return;

    try {
      await FirebaseFirestore.instance
          .collection('group')
          .doc(_currentGroupCode)
          .collection('users')
          .doc(participantUid)
          .update({
        'tasks': FieldValue.arrayRemove([task.toMap()]),
      });
    } catch (e) {
      print("Error removing task from Firestore: $e");
    }
  }

  Future<void> toggleTaskCompletion({
    required String participantUid,
    required GroupTask task,
    required bool isCompleted,
  }) async {
    if (_currentGroupCode == null) return;

    try {
      final userDocRef = FirebaseFirestore.instance
          .collection('group')
          .doc(_currentGroupCode)
          .collection('users')
          .doc(participantUid);

      final docSnapshot = await userDocRef.get();
      final currentTasksData =
          List<Map<String, dynamic>>.from(docSnapshot.data()?['tasks'] ?? []);

      final updatedTasks = currentTasksData.map((taskMap) {
        if (taskMap['title'] == task.title) {
          return {...taskMap, 'isDone': isCompleted};
        }
        return taskMap;
      }).toList();

      await userDocRef.update({'tasks': updatedTasks});
    } catch (e) {
      print("Error toggling task completion: $e");
    }
  }

  bool get hasStarted =>
      started && _endTime != null && DateTime.now().isBefore(_endTime!);

  String get remainingTimeFormatted {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final hours = twoDigits(_remainingTime.inHours);
    final minutes = twoDigits(_remainingTime.inMinutes.remainder(60));
    final seconds = twoDigits(_remainingTime.inSeconds.remainder(60));
    return '$hours:$minutes:$seconds';
  }

  Future<void> syncWithFirestore(String groupCode) async {
    final doc =
        await FirebaseFirestore.instance.collection('group').doc(groupCode).get();
    final data = doc.data();
    final session = data?['session'];

    if (session != null && session['started'] == true) {
      final Timestamp start = session['startTime'];
      final Timestamp end = session['endTime'];
      startTime = start.toDate();
      _endTime = end.toDate();

      final now = DateTime.now();
      if (_endTime!.isAfter(now)) {
        _remainingTime = _endTime!.difference(now);
        started = true;
        _startCountdown(groupCode);
      } else {
        _remainingTime = Duration.zero;
        started = false;
        await FirebaseFirestore.instance
            .collection('group')
            .doc(groupCode)
            .update({'session.started': false});
        // عند انتهاء الجلسة، قم بتشغيل منطق المكافأة هنا.
        _handleSessionEndReward();
      }
    } else {
      _remainingTime = Duration.zero;
      started = false;
    }
    notifyListeners();
  }

  Future<void> startGroupSession(
    String groupCode,
    String uid,
    String name,
  ) async {
    try {
      final groupDoc =
          FirebaseFirestore.instance.collection('group').doc(groupCode);
      final now = DateTime.now();
      final end = now.add(Duration(minutes: focusDuration));
      final startTimeStamp = Timestamp.fromDate(now);
      final endTimeStamp = Timestamp.fromDate(end);

      await groupDoc.update({
        'session': {
          'started': true,
          'startTime': startTimeStamp,
          'endTime': endTimeStamp,
          'owner': uid,
        },
      });

      _endTime = end;
      _remainingTime = Duration(minutes: focusDuration);
      started = true;
      _startCountdown(groupCode);
      notifyListeners();
    } catch (e) {
      print("Error starting session: $e");
    }
  }

  void _startCountdown(String groupCode) {
    _timer?.cancel();

    _timer = Timer.periodic(const Duration(seconds: 1), (_) async {
      final now = DateTime.now();
      if (_endTime == null) return;

      final remaining = _endTime!.difference(now);

      if (remaining.isNegative) {
        _timer?.cancel();
        _remainingTime = Duration.zero;
        started = false;
        await FirebaseFirestore.instance
            .collection('group')
            .doc(groupCode)
            .update({'session.started': false});

        // عند انتهاء الجلسة، قم بتشغيل منطق المكافأة هنا.
        _handleSessionEndReward();
      } else {
        _remainingTime = remaining;

        final totalDuration = Duration(minutes: focusDuration);
        final progressRatio = totalDuration.inSeconds > 0
            ? (totalDuration - _remainingTime).inSeconds /
                totalDuration.inSeconds
            : 0.0;

        final currentUserUid = FirebaseAuth.instance.currentUser?.uid;
        if (currentUserUid != null) {
          final userDoc = _participants.firstWhereOrNull((p) => p.uid == currentUserUid);
          if (userDoc != null && userDoc.status == 'focused') {
            await FirebaseFirestore.instance
                .collection('group')
                .doc(groupCode)
                .collection('users')
                .doc(currentUserUid)
                .update({'progress': progressRatio});
          }
        }
      }
      notifyListeners();
    });
  }

  void _handleSessionEndReward() {
    // هنا يمكننا إطلاق حدث أو استخدام Provider آخر للتنقل
    // بما أننا لا نستطيع استخدام Navigator.push هنا مباشرةً (لأننا لسنا في Widget BuildContext)
    // يمكننا إما:
    // 1. استخدام callback (دالة يتم تمريرها) من SessionPage.
    // 2. استخدام StreamController لبث حدث يمكن لـ SessionPage الاستماع إليه.
    // 3. ببساطة، SessionPage يمكنها التحقق من groupTimer.started وتصرف بناءً على ذلك.

    // أفضل طريقة هي جعل SessionPage تراقب groupTimer.started
    // وحالما تصبح false، تقوم بفحص المؤهلين والانتقال.
    // لذا، هذه الدالة ستكون فارغة الآن، ولكنها علامة لمكان المنطق الذي قد ترغب في إضافته.
    print("Session ended. Checking for reward game qualifications...");
    // لا يوجد كود هنا مباشرة للتنقل، بل سيتم التعامل معه في SessionPage.
    // قم فقط بتحديث الحالة (إذا كان هناك ما يلزم هنا)
    notifyListeners(); // مهم للتأكد من أن SessionPage تُعيد بناء نفسها
  }

  void stopSession(String groupCode) async {
    await FirebaseFirestore.instance.collection('group').doc(groupCode).update({
      'session.started': false,
    });
    started = false;
    _timer?.cancel();
    _remainingTime = Duration.zero;
    notifyListeners();
    _handleSessionEndReward();
  }

  Future<void> addPoints(String groupCode, String userId, int points) async {
    final userDoc = FirebaseFirestore.instance
        .collection('group')
        .doc(groupCode)
        .collection('users')
        .doc(userId);

    await userDoc.update({'points': FieldValue.increment(points)});
  }

  @override
  void dispose() {
    _timer?.cancel();
    _usersSubscription?.cancel();
    super.dispose();
  }

 
}
extension IterableExtension<T> on Iterable<T> {
  T? firstWhereOrNull(bool Function(T element) test) {
    for (var element in this) {
      if (test(element)) {
        return element;
      }
    }
    return null;
  }
}