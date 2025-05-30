import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_application_3/GroupRepository.dart';
import 'package:flutter_application_3/SessionRepository.dart';
import 'package:flutter_application_3/models/SessionGroup.dart';
import 'package:flutter_application_3/sessionPage.dart';
import 'package:flutter_application_3/sessionTaskModul.dart'; // يجب أن يحتوي SessionParticipant على name و playedRewardGame

class GroupTimerProvider with ChangeNotifier {
  final GroupRepository _groupRepository;
  final SessionRepository _sessionRepository;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Timer? _timer;
  GroupSession? _currentSession;
  Duration _remainingTime = Duration.zero;
  bool _isRunning = false;
  List<SessionParticipant> _participants = [];
  List<SessionTask> _currentUserTasks = [];

  StreamSubscription? _sessionSubscription;
  StreamSubscription? _participantsSubscription;
  String? _activeGroupId;
  // داخل class GroupTimerProvider
// ... (المتغيرات الموجودة) ...
bool _sessionJustEnded = false; // متغير لتتبع ما إذا كانت الجلسة قد انتهت للتو

// Getter للوصول إلى العلامة من الخارج
bool get sessionJustEnded => _sessionJustEnded;
  
    GroupTimerProvider({
    required GroupRepository groupRepository,
    required SessionRepository sessionRepository,
  }) : _groupRepository = groupRepository,
       _sessionRepository = sessionRepository {
    print("GroupTimerProvider: Constructor CALLED");
  }

  // Getters
  GroupSession? get currentSession => _currentSession;
  Duration get remainingTime => _remainingTime;
  bool get isRunning => _isRunning;
  bool get started => _isRunning; // للتوافق مع SessionPage
  List<SessionParticipant> get participants => _participants;
  List<SessionTask> get currentUserTasks => _currentUserTasks;
  String? get activeGroupId => _activeGroupId;

  String get remainingTimeFormatted {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final hours = twoDigits(_remainingTime.inHours);
    final minutes = twoDigits(_remainingTime.inMinutes.remainder(60));
    final seconds = twoDigits(_remainingTime.inSeconds.remainder(60));
    return '$hours:$minutes:$seconds';
  }

  Set<String> _qualifiedUids = {};
  Set<String> get qualifiedParticipantUidsForRewardGame => _qualifiedUids;
  String getRemainingTimeFormattedForGroup(String groupId) {
    if (groupId == _activeGroupId && _currentSession != null && _isRunning) {
      print(
        "GroupTimerProvider: getRemainingTimeFormattedForGroup for $groupId (active) -> $remainingTimeFormatted",
      );
      return remainingTimeFormatted;
    }
    print(
      "GroupTimerProvider: getRemainingTimeFormattedForGroup for $groupId (inactive or no session) -> 00:00:00",
    );
    return "00:00:00";
  }

  int getParticipantCountForGroup(String groupId) {
    if (groupId == _activeGroupId && _currentSession != null) {
      print(
        "GroupTimerProvider: getParticipantCountForGroup for $groupId (active) -> ${_participants.length}",
      );
      return _participants.length;
    }
    print(
      "GroupTimerProvider: getParticipantCountForGroup for $groupId (inactive or no session) -> 0",
    );
    return 0;
  }

  bool isSessionActive(String groupId) {
    final isActive =
        groupId == _activeGroupId &&
        _currentSession != null &&
        _currentSession!.status == 'active' &&
        _isRunning;
    print(
      "GroupTimerProvider: isSessionActive for $groupId -> $isActive (ActiveGroupId: $_activeGroupId, SessionStatus: ${_currentSession?.status}, IsRunning: $_isRunning)",
    );
    return isActive;
  }

// داخل class GroupTimerProvider
void _markSessionAsJustEnded() {
  print("GTP: Marking session as just ended.");
  _sessionJustEnded = true;
  // لا تستدعي notifyListeners() هنا بالضرورة،
  // لأن الدالة التي تستدعي هذه (مثل _handleSessionEnd) ستقوم بذلك.
}
// داخل class GroupTimerProvider
void clearSessionJustEndedFlag() {
  if (_sessionJustEnded) { // فقط قم بالتغيير والإعلام إذا كانت العلامة فعلاً true
    print("GTP: Clearing sessionJustEnded flag.");
    _sessionJustEnded = false;
    notifyListeners(); // أبلغي الواجهة بهذا التغيير إذا كانت تعتمد عليه
  }
}
// داخل GroupTimerProvider._handleSessionEnd
void _handleSessionEnd({bool isAutoEnd = false}) {
  // ... (الكود الموجود لإيقاف المؤقت وتحديث _isRunning) ...
  _timer?.cancel();
  _timer = null;
  bool wasRunning = _isRunning;
  _isRunning = false;

  final sessionToEndId = _currentSession?.id;
  final groupIdToEnd = _activeGroupId;

  if (wasRunning || (isAutoEnd && _currentSession?.status == 'active')) {
    if (sessionToEndId != null && groupIdToEnd != null) {
      if (_currentSession?.status == 'active') {
        print("GTP._handleSessionEnd: Requesting SessionRepository to end session $sessionToEndId.");
        _sessionRepository.endSession(groupId: groupIdToEnd, sessionId: sessionToEndId)
            .then((_) { /* ... */ })
            .catchError((e) { /* ... */ });
      }
    }

    // --- !!! التعديل الهام هنا !!! ---
    if (_participants.isNotEmpty) { // تأكدي من أن قائمة المشاركين ليست فارغة قبل الحساب
       print("GTP._handleSessionEnd: Recalculating qualified participants before final notify.");
       _calculateAndSetQualifiedParticipants();
    }
    _markSessionAsJustEnded(); // <-- استدعاء الدالة الجديدة هنا
    // -----------------------------------

  } else if (sessionToEndId != null && groupIdToEnd != null && _currentSession?.status != 'active' && !_sessionJustEnded) {
      // إذا كانت الجلسة بالفعل غير نشطة ولم يتم وضع علامة "انتهت للتو" من قبل
      print("GTP._handleSessionEnd: Session $sessionToEndId already not active. Ensuring qualification and justEnded flag are set.");
      if (_participants.isNotEmpty) {
          _calculateAndSetQualifiedParticipants();
      }
      _markSessionAsJustEnded();
  } else {
    print("GTP._handleSessionEnd: Conditions not met to process session end fully or already processed.");
  }
  notifyListeners(); // استدعاء notifyListeners مرة واحدة في النهاية
}

  Future<void> initializeGroupSessionListeners({
    required String groupId,
    required String sessionId, // <-- المعامل الجديد
  }) async {
    print(
      "GTP.init: Called for groupId: '$groupId', sessionId: '$sessionId'. Current active: '$_activeGroupId' / '${_currentSession?.id}'",
    );

    if (_activeGroupId == groupId &&
        _currentSession?.id == sessionId &&
        (_sessionSubscription != null || _participantsSubscription != null)) {
      print(
        "GTP.init: Listeners might already be active for this exact session. Not re-initializing fully.",
      );
      notifyListeners();
      return;
    }

    await _sessionSubscription?.cancel();
    _sessionSubscription = null;
    await _participantsSubscription?.cancel();
    _participantsSubscription = null;
    _resetSessionState();

    _activeGroupId = groupId; // حدد المجموعة النشطة
    // لا يوجد _currentSession هنا بعد، سياتي من المستمع

    print(
      "GTP.init: State reset. Attempting to listen to session '$sessionId' for group '$groupId'.",
    );

    try {
      // ابدأ الاستماع مباشرة للجلسة المحددة
      // _listenToSessionUpdates ستقوم بتحديث _currentSession وأيضاً _remainingTime و _isRunning
      _listenToSessionUpdates(sessionId);
      _listenToParticipantsUpdates(groupId, sessionId);

      // لا حاجة لجلب بيانات الجلسة الأولية هنا بشكل منفصل،
      // لأن _listenToSessionUpdates ستتعامل مع أول event من الـ stream.
      // فقط تأكدي أن _listenToSessionUpdates قادرة على تهيئة _remainingTime و _isRunning بشكل صحيح عند أول event.
    } catch (e, s) {
      print(
        "GTP.init: CRITICAL Error during initial setup of listeners for session '$sessionId': $e\n$s",
      );
      _resetSessionState(); // إعادة تعيين كامل عند خطأ فادح
      notifyListeners(); // تأكد من إعلام الواجهة بالحالة المعاد تعيينها
    }
    // notifyListeners() سيتم استدعاؤها من داخل _listenToSessionUpdates و _listenToParticipantsUpdates عند وصول البيانات
  }

  void _listenToSessionUpdates(String sessionId) {
    if (_activeGroupId == null) {
      print(
        "GroupTimerProvider: _listenToSessionUpdates Aborted - null _activeGroupId for session $sessionId",
      );
      return;
    }
    _sessionSubscription?.cancel();
    print(
      "GroupTimerProvider: Subscribing to session updates for $_activeGroupId / $sessionId",
    );
    _sessionSubscription = _sessionRepository
        .getSessionStream(_activeGroupId!, sessionId)
        .listen(
          (sessionFromFirestore) {
            print(
              "GroupTimerProvider: Session update from Firestore: ${sessionFromFirestore?.id}, Status: ${sessionFromFirestore?.status}, FirestoreDuration: ${sessionFromFirestore?.initialDuration?.inSeconds}s, LocalRemaining: $_remainingTime",
            );

            if (sessionFromFirestore == null) {
              if (_currentSession?.id == sessionId) {
                print(
                  "GroupTimerProvider: Session $sessionId deleted/inaccessible. Handling end.",
                );
                _handleSessionEnd(isAutoEnd: true);
              }
              return; // لا تستدعي notifyListeners() هنا لأن _handleSessionEnd ستقوم بذلك
            }
            final String? previousLocalSessionStatus = _currentSession?.status;
            final bool previousIsRunning = _isRunning;

            final bool statusChanged =
                _currentSession?.status != sessionFromFirestore.status;
            _currentSession = sessionFromFirestore;

            if (_currentSession!.status == 'active') {
              if (_currentSession!.initialDuration != null &&
                  _currentSession!.initialDuration!.inSeconds > 0) {
                final now = DateTime.now();
                final startTime = _currentSession!.startedAt.toDate();
                final elapsedTime = now.difference(startTime);
                Duration calculatedFirestoreRemainingTime =
                    _currentSession!.initialDuration! - elapsedTime;
                calculatedFirestoreRemainingTime =
                    calculatedFirestoreRemainingTime.isNegative
                        ? Duration.zero
                        : calculatedFirestoreRemainingTime;

                if (!_isRunning) {
                  _remainingTime = calculatedFirestoreRemainingTime;
                  print(
                    "GTP.listener: Initial time set from Firestore for session $sessionId: ${_remainingTime.inSeconds}s",
                  );
                } else if ((_remainingTime - calculatedFirestoreRemainingTime)
                        .abs()
                        .inSeconds >
                    5) {
                  print(
                    "GTP.listener: Syncing remaining time for $sessionId. Local: $_remainingTime, Firestore Calc: $calculatedFirestoreRemainingTime",
                  );
                  _remainingTime = calculatedFirestoreRemainingTime;
                }

                if (_remainingTime.inSeconds <= 0 && _isRunning) {
                  _handleSessionEnd(isAutoEnd: true);
                } else if (_remainingTime.inSeconds > 0 && !_isRunning) {
                  print(
                    "GTP.listener: Session $sessionId is active with time, starting countdown. Remaining: $_remainingTime",
                  );
                  _isRunning = true;
                  _startCountdown();
                }
              } else {
                print(
                  "GroupTimerProvider: Warning - Active session ${sessionFromFirestore.id} has no valid initialDuration. Stopping timer.",
                );
                if (_isRunning) {
                  _timer?.cancel();
                  _isRunning = false;
                  _remainingTime = Duration.zero;
                }
              }
            }else { // حالة الجلسة من Firestore ليست 'active' (completed, cancelled, etc.)
      print("GTP._listen: Session ${sessionFromFirestore.id} status from Firestore is '${_currentSession!.status}'. Handling end.");
      // إذا تغيرت الحالة من 'active' أو كان المؤقت لا يزال يعمل
      if (previousLocalSessionStatus == 'active' || previousIsRunning) { 
           _handleSessionEnd(isAutoEnd: false); // ليست نهاية تلقائية بسبب الوقت، بل تغيير حالة
      } else {
          // إذا كانت الحالة بالفعل غير نشطة والمؤقت لا يعمل، فقط تأكد من أن الحالة المحلية متناسقة
          _resetSessionStateIfNeeded(expectedGroupId: _activeGroupId, expectedSessionId: sessionId);
      }
    }

          },
          onError: (error) {
            print(
              "GroupTimerProvider: Error in session stream for $sessionId: $error",
            );
            if (_currentSession?.id == sessionId) _resetSessionState();
          },
        );
  }

  void _listenToParticipantsUpdates(String groupId, String sessionId) {
    _participantsSubscription?.cancel(); // Cancel previous before starting new
    print(
      "GroupTimerProvider: Subscribing to participants for $groupId / $sessionId",
    );
    _participantsSubscription = _sessionRepository
        .getParticipantsStream(
          groupId: groupId,
          sessionId: sessionId,
        ) // Ensure this returns Stream<List<SessionParticipant>>
        .listen(
          (participantsList) {
            print(
              "GroupTimerProvider: Participants update. Count: ${participantsList.length}",
            );
            _participants = participantsList;
            final currentUserUid = _auth.currentUser?.uid;
            if (currentUserUid != null) {
              try {
                final currentParticipant = _participants.firstWhere(
                  (p) => p.userId == currentUserUid,
                );
                _currentUserTasks = currentParticipant.tasks;
              } catch (e) {
                _currentUserTasks = [];
              }
            }
            _calculateAndSetQualifiedParticipants();
            notifyListeners();
          },
          onError: (error) {
            print(
              "GroupTimerProvider: Error in participants stream for $sessionId: $error",
            );
            _participants = [];
            _currentUserTasks = [];
            notifyListeners();
          },
        );
  }


Future<String?> startGroupSession({ // <--- تغيير نوع الإرجاع إلى Future<String?>
  required String groupId,
  required String userId,
  required Duration duration,
}) async {
  print(
    "GroupTimerProvider: startGroupSession called - Group: $groupId, User: $userId, Duration: ${duration.inSeconds}s",
  );
  if (_isRunning &&
      _activeGroupId == groupId &&
      _currentSession?.status == 'active') {
    print("GroupTimerProvider: Session already running for this group. Returning current session ID: ${_currentSession?.id}");
    return _currentSession?.id; // إرجاع ID الجلسة الحالية إذا كانت نشطة بالفعل لنفس المجموعة
  }
  if (_isRunning && _activeGroupId != null && _activeGroupId != groupId) {
    print(
      "GroupTimerProvider: Another session for group $_activeGroupId is active. Please end it first.",
    );
    throw Exception("Another session is active in a different group.");
  }

  try {
    await _sessionSubscription?.cancel();
    _sessionSubscription = null;
    await _participantsSubscription?.cancel();
    _participantsSubscription = null;
    _resetSessionState(); // نظف الحالة قبل البدء
    _activeGroupId = groupId;

    final Timestamp sessionActualStartTime = Timestamp.now();
    // تأكدي أن _sessionRepository.startSession تُرجع Future<String> (وهو sessionId)
    final String sessionId = await _sessionRepository.startSession(
      groupId: groupId,
      userId: userId,
      duration: duration,
    );

    if (sessionId.isEmpty) { // تحقق إضافي إذا كان من الممكن أن تُرجع startSession سلسلة فارغة عند الفشل
        print("GroupTimerProvider: SessionRepository.startSession returned empty session ID.");
        _resetSessionState();
        return null;
    }

    _currentSession = GroupSession(
      id: sessionId,
      groupId: groupId,
      createdBy: userId,
      startedAt: sessionActualStartTime,
      status: 'active',
      initialDuration: duration,
    );
    _remainingTime = duration;
    _isRunning = true;
    _participants = [];
    _currentUserTasks = [];
    _qualifiedUids.clear();

    print(
      "GroupTimerProvider: Local state set after start: SessionID=$sessionId, Remaining=${_remainingTime.inSeconds}s",
    );

    _listenToSessionUpdates(sessionId);
    _listenToParticipantsUpdates(groupId, sessionId);
    _startCountdown();
    notifyListeners();
    
    return sessionId; // <--- إرجاع معرّف الجلسة الجديد

  } catch (e, s) {
    print('GroupTimerProvider: CRITICAL Failed to start session: $e\n$s');
    _resetSessionState();
    // يمكنك اختيار إما throw Exception أو إرجاع null
    // throw Exception('Failed to start session: $e'); 
    return null; // <--- إرجاع null في حالة الخطأ
  }
}
 
  Future<void> joinSession({
    required BuildContext context,
    required String groupId,
    required String sessionId,
    required String userId,
    required String username,
    required List<SessionTask> tasks,
  }) async {
    print(
      "GroupTimerProvider: User $userId attempting to join session $sessionId of group $groupId",
    );
    try {
      await _sessionRepository.joinSession(
        groupId: groupId,
        sessionId: sessionId,
        userId: userId,
        username: username,
        tasks: tasks,
      );
      _currentUserTasks = tasks;
      if (_activeGroupId != groupId || _currentSession?.id != sessionId) {
        print(
          "GroupTimerProvider: Joining a session different from current active. Initializing listeners for $groupId / $sessionId",
        );
        await initializeGroupSessionListeners(
          groupId: '$groupId',
          sessionId: '$sessionId',
        );
      } else {
        print(
          "GroupTimerProvider: User $userId joined currently active session. Listener should update participants.",
        );
      }
      notifyListeners();
    } catch (e) {
      print('GroupTimerProvider: Failed to join session: $e');
      throw Exception('Failed to join session: $e');
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SessionPage(
          groupCode: groupId,
          sessionId: sessionId,
        ),
      ),
    );
  }

  Future<void> leaveSession() async {
    final currentUserUid = _auth.currentUser?.uid;
    if (_currentSession == null ||
        currentUserUid == null ||
        _activeGroupId == null) {
      print(
        "GroupTimerProvider: Cannot leave session - no active session or user. CurrentSession: ${_currentSession?.id}, ActiveGroup: $_activeGroupId",
      );
      return;
    }
    print(
      "GroupTimerProvider: User $currentUserUid leaving session ${_currentSession!.id} of group $_activeGroupId",
    );
    try {
      await _sessionRepository.updateParticipantStatus(
        // Ensure this is implemented
        groupId: _activeGroupId!,
        sessionId: _currentSession!.id,
        userId: currentUserUid,
        status: 'left',
      );
      if (currentUserUid == _auth.currentUser?.uid) _currentUserTasks = [];

      // Check if this was the last active participant
      // The listener _listenToParticipantsUpdates will update _participants
      // We might need a slight delay or re-check _participants after Firestore update.
      // For now, assume the listener will update _participants quickly.
      final remainingActiveParticipants =
          _participants
              .where(
                (p) =>
                    (p.status == 'joined' || p.status == 'active') &&
                    p.userId != currentUserUid,
              )
              .toList();
      print(
        "GroupTimerProvider: After $currentUserUid left, remaining active participants: ${remainingActiveParticipants.length}",
      );

      if (remainingActiveParticipants.isEmpty &&
          _participants.any((p) => p.userId == currentUserUid)) {
        print(
          "GroupTimerProvider: Last active member left. Ending session ${_currentSession!.id}.",
        );
        await endCurrentSession(isAutoEnd: false);
      }
      notifyListeners();
    } catch (e) {
      print('GroupTimerProvider: Failed to leave session: $e');
      throw Exception('Failed to leave session: $e');
    }
  }

  Future<void> endCurrentSession({bool isAutoEnd = false}) async {
    if (_currentSession == null || _activeGroupId == null) {
      print(
        "GroupTimerProvider: No current session to end. CurrentSession: ${_currentSession?.id}, ActiveGroup: $_activeGroupId",
      );
      return;
    }
    // Prevent multiple calls to end session if already not running and not an auto-end
    if (!_isRunning && !isAutoEnd && _currentSession?.status != 'active') {
      print(
        "GroupTimerProvider: Session ${_currentSession!.id} already not running or not active. Not ending again.",
      );
      return;
    }
    print(
      "GroupTimerProvider: Ending current session ${_currentSession!.id} for group $_activeGroupId. IsAutoEnd: $isAutoEnd",
    );
    try {
      await _sessionRepository.endSession(
        // Ensure this is implemented
        groupId: _activeGroupId!,
        sessionId: _currentSession!.id,
      );
      // Listener _listenToSessionUpdates should pick up the status change to 'completed' or 'ended'
      // and then call _handleSessionEnd or _resetSessionState.
      // Forcing a local stop of timer if it was an explicit call.
      if (!isAutoEnd) {
        // If user explicitly ends it
        _timer?.cancel();
        _isRunning = false;
        // The listener will eventually call _handleSessionEnd which calls _resetSessionState.
        // To make UI update faster, we can anticipate this.
        _currentSession = _currentSession?.copyWith(
          status: 'completed',
          endedAt: Timestamp.now(),
        ); // Optimistic update
        _remainingTime = Duration.zero;
        notifyListeners();
      }
    } catch (e) {
      print('GroupTimerProvider: Failed to end session: $e');
      throw Exception('Failed to end session: $e');
    }
  }

  Future<void> updateTaskStatus({
    required String userId,
    required SessionTask task,
    required bool isCompleted,
  }) async {
    if (_currentSession == null || _activeGroupId == null) {
      print(
        "GroupTimerProvider: Cannot update task status, no active session.",
      );
      return;
    }
    print(
      "GroupTimerProvider: Updating task ${task.id} for user $userId to $isCompleted in session ${_currentSession!.id}",
    );
    try {
      await _sessionRepository.updateTaskStatus(
        groupId: _activeGroupId!,
        sessionId: _currentSession!.id,
        userId: userId,
        task: task.copyWith(isDone: isCompleted),
        isCompleted: isCompleted,
      );
      if (userId == _auth.currentUser?.uid) {
        final taskIndex = _currentUserTasks.indexWhere((t) => t.id == task.id);
        if (taskIndex != -1) {
          _currentUserTasks[taskIndex] = _currentUserTasks[taskIndex].copyWith(
            isDone: isCompleted,
          );
        }
      }
      notifyListeners();
    } catch (e) {
      print('GroupTimerProvider: Failed to update task status: $e');
      throw Exception('Failed to update task status: $e');
    }
  }

  void _calculateAndSetQualifiedParticipants() {
    _qualifiedUids.clear();
    for (var participant in _participants) {
      if (participant.tasks.isNotEmpty) {
        double completion = calculateTaskCompletionPercentage(participant);
        if (completion >= 0.50 && !participant.playedRewardGame) {
          _qualifiedUids.add(participant.userId);
        }
      }
    }
    print(
      "GroupTimerProvider: Qualified UIDs for reward game: $_qualifiedUids",
    );
  }

  double calculateTaskCompletionPercentage(SessionParticipant participant) {
    if (participant.tasks.isEmpty) return 0.0;
    final completedCount =
        participant.tasks.where((task) => task.isDone).length;
    final percentage = completedCount / participant.tasks.length;
    print(
      "GroupTimerProvider: Participant ${participant.userId} completion: $completedCount/${participant.tasks.length} = $percentage",
    );
    return percentage;
  }

  Future<void> markParticipantAsPlayedRewardGame(
    String participantUid,
    int pointsToAdd,
  ) async {
    if (_currentSession == null || _activeGroupId == null) {
      print(
        "GroupTimerProvider: Cannot mark played reward, no active session.",
      );
      return;
    }
    print(
      "GroupTimerProvider: Marking participant $participantUid as played reward game, adding $pointsToAdd points for group $_activeGroupId.",
    );
    try {
      await _sessionRepository.updateParticipantPlayedReward(
        // Ensure this is implemented
        groupId: _activeGroupId!,
        sessionId: _currentSession!.id,
        userId: participantUid,
        played: true,
      );
      await _groupRepository.addMemberPoints(
        // Ensure this is implemented
        groupId: _activeGroupId!,
        userId: participantUid,
        points: pointsToAdd,
      );
      // State will be updated by listeners
    } catch (e) {
      print(
        "GroupTimerProvider: Error marking played reward or adding points: $e",
      );
    }
  }

  void _startCountdown() {
    _timer?.cancel();
    if (!_isRunning)
      _isRunning = true; // Ensure isRunning is true when countdown starts
    print(
      "GroupTimerProvider: Starting countdown. Remaining: ${_remainingTime.inSeconds}s. IsRunning: $_isRunning",
    );
    notifyListeners(); // Notify that timer state might have changed
    _timer = Timer.periodic(const Duration(seconds: 1), (timerInstance) {
      if (!_isRunning) {
        // If isRunning became false externally, stop the timer
        timerInstance.cancel();
        _timer = null;
        print(
          "GroupTimerProvider: Countdown stopped because _isRunning became false.",
        );
        return;
      }
      if (_remainingTime.inSeconds > 0) {
        _remainingTime -= const Duration(seconds: 1);
        // print("GroupTimerProvider: Tick. Remaining: ${_remainingTime.inSeconds}s"); // Optional: for verbose ticking
        notifyListeners();
      } else {
        print(
          "GroupTimerProvider: Countdown reached zero for session ${_currentSession?.id}. Handling end.",
        );
        _handleSessionEnd(
          isAutoEnd: true,
        ); // Timer reached zero, this is an auto-end
      }
    });
  }


  void _resetSessionStateIfNeeded({
    String? expectedGroupId,
    String? expectedSessionId,
  }) {
    // Reset if there's no specific session we are trying to preserve,
    // OR if the session we are focused on is indeed the one that's no longer active.
    bool needsReset =
        (expectedGroupId == null && expectedSessionId == null) ||
        (_activeGroupId == expectedGroupId &&
            _currentSession?.id == expectedSessionId &&
            _currentSession?.status != 'active') ||
        (_activeGroupId != null &&
            _currentSession == null); // If active group is set but no session

    if (needsReset) {
      print(
        "GroupTimerProvider: Condition for reset met in _resetSessionStateIfNeeded. Resetting.",
      );
      _resetSessionState();
    } else {
      print(
        "GroupTimerProvider: Condition for reset NOT met in _resetSessionStateIfNeeded. Active: $_activeGroupId/${_currentSession?.id}, Expected: $expectedGroupId/$expectedSessionId, Status: ${_currentSession?.status}",
      );
    }
  }

  void _resetSessionState() {
    print(
      "GroupTimerProvider: FULL RESET of session state. Cancelling subscriptions.",
    );
    _timer?.cancel();
    _timer = null;
    _sessionSubscription?.cancel();
    _sessionSubscription = null;
    _participantsSubscription?.cancel();
    _participantsSubscription = null;
      _sessionJustEnded = false; // <--- أضيفي هذا السطر

    _currentSession = null;
    _remainingTime = Duration.zero;
    _isRunning = false;
    _participants = [];
    _currentUserTasks = [];
    _qualifiedUids.clear();
    _activeGroupId = null;
    notifyListeners();
  }

  void clearAllParticipantsTasks() {
    if (_currentSession != null && _activeGroupId != null) {

      _participants.forEach((p) => p.tasks.clear());
      _currentUserTasks.clear();
      print(
        "GroupTimerProvider: Cleared tasks locally for session: ${_currentSession!.id}",
      );
    }
    notifyListeners();
  }

  @override
  void dispose() {
    print(
      "GroupTimerProvider: Disposing Provider. Cancelling timer and subscriptions.",
    );
    _timer?.cancel();
    _sessionSubscription?.cancel();
    _participantsSubscription?.cancel();
    super.dispose();
  }
}
