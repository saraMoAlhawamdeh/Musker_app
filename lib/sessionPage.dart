import 'package:flutter/material.dart';
import 'package:flutter_application_3/GroupTimerProvider.dart';
import 'package:flutter_application_3/Groups/GroupTask.dart';
import 'package:flutter_application_3/game.dart'; // لـ DrawingGuessingGame
import 'package:flutter_application_3/models/SessionGroup.dart';
import 'package:flutter_application_3/sessionTaskModul.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';

class SessionPage extends StatefulWidget {
  final String groupCode; // هذا هو groupId
  final String sessionId;
  const SessionPage({super.key, required this.groupCode, required this.sessionId});

  @override
  State<SessionPage> createState() => _SessionPageState();
}

class _SessionPageState extends State<SessionPage> {
  final String? _currentUserUid = FirebaseAuth.instance.currentUser?.uid;
  bool _rewardGameOfferedThisSession =
      false; // لتتبع إذا تم عرض المكافأة لهذه الجلسة

  @override
  void initState() {
    super.initState();
    if (_currentUserUid == null) return;

    // في SessionPage.initState
WidgetsBinding.instance.addPostFrameCallback((_) {
  if (mounted) {
    final groupTimer = Provider.of<GroupTimerProvider>(context, listen: false);
    print('********************************* ${widget.groupCode}, sessionId:${widget.sessionId}');
    groupTimer.initializeGroupSessionListeners(
      groupId: widget.groupCode, // مرر الـ ID الفعلي للمجموعة
      sessionId: widget.sessionId, // مرر sessionId
    );
    groupTimer.addListener(_checkSessionEndAndReward);
  }
});

  }

  @override
  void dispose() {
    super.dispose();
  }

  void _checkSessionEndAndReward() async {
    if (!mounted) return;
    final groupTimer = Provider.of<GroupTimerProvider>(context, listen: false);
    print("---------------------------------------------");
    print("SessionPage: groupTimer.started = ${groupTimer.started}");
    print("SessionPage: groupTimer.currentSession ID = ${groupTimer.currentSession?.id}", );
    print("SessionPage: groupTimer.currentSession Status = ${groupTimer.currentSession?.status}",);
    print( "SessionPage: _rewardGameOfferedThisSession = $_rewardGameOfferedThisSession" );

    if (!groupTimer.started &&
        groupTimer.currentSession == null &&
        !_rewardGameOfferedThisSession) {
      if (_currentUserUid != null) {
        final SessionParticipant? currentUserParticipant = groupTimer
            .participants
            .firstWhere(
              (p) => p.userId == _currentUserUid,
              orElse:
                  () => SessionParticipant(
                    userId: _currentUserUid!,
                    sessionId: groupTimer.currentSession?.id ?? '',
                    name: "Not Found",
                    tasks: [],
                    playedRewardGame: true,
                  ),
            );

        if (currentUserParticipant!.userId.isEmpty)
          return; 

        final bool isCurrentUserQualified = groupTimer
            .qualifiedParticipantUidsForRewardGame
            .contains(_currentUserUid);
        final bool hasCurrentUserPlayedRewardGame =
            currentUserParticipant.playedRewardGame;

        if (isCurrentUserQualified && !hasCurrentUserPlayedRewardGame) {
          _rewardGameOfferedThisSession =
              true; // ضع علامة أنه تم عرض المكافأة لهذه الجلسة

          double completionPercentage = groupTimer
              .calculateTaskCompletionPercentage(currentUserParticipant!);
          int pointsToAdd = (completionPercentage * 100).round();

          if (!mounted) return;
          showDialog(
            context: context,
            barrierDismissible: false,
            builder: (BuildContext dialogContext) {
              return AlertDialog(
                backgroundColor: const Color.fromARGB(255, 50, 65, 97),
                title: const Text(
                  "Congratulations!",
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      "You completed over 50% of your tasks. Let's play a reward game!",
                      style: TextStyle(color: Colors.white),
                    ),
                    const SizedBox(height: 16),
                    Image.asset("image/cont.png", height: 80),
                  ],
                ),
                actions: [
                  TextButton(
                    onPressed: () async {
                      await groupTimer.markParticipantAsPlayedRewardGame(
                        _currentUserUid!,
                        pointsToAdd,
                      );
                      if (!mounted) return;
                      Navigator.of(dialogContext).pop();
                      Navigator.of(context).pushReplacement(
                        MaterialPageRoute(
                          builder:
                              (context) => DrawingGuessingGame(
                                groupId: widget.groupCode,
                              ),
                        ),
                      );
                    },
                    child: const Text(
                      "Start Game",
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.of(dialogContext).pop();
                      // يمكنك إضافة منطق هنا إذا أراد المستخدم العودة لاحقاً
                    },
                    child: const Text(
                      "Maybe Later",
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              );
            },
          );
        } else if (!isCurrentUserQualified &&
            !hasCurrentUserPlayedRewardGame &&
            !_rewardGameOfferedThisSession) {
          _rewardGameOfferedThisSession = true; // ضع علامة
          if (!mounted) return;
          showDialog(
            context: context,
            barrierDismissible: true,
            builder: (BuildContext dialogContext) {
              return AlertDialog(
                backgroundColor: const Color.fromARGB(255, 50, 65, 97),
                title: const Text(
                  "Session Ended",
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      "You didn't qualify for the reward game this time. Better luck next session!",
                      style: TextStyle(color: Colors.white),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    Image.asset("image/sad.png", height: 60),
                  ],
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    child: const Text(
                      "OK",
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              );
            },
          );
        }
      }
    } else if (groupTimer.started) {
      _rewardGameOfferedThisSession =
          false; // إعادة تعيين عند بدء جلسة جديدة أو استئنافها
    }
  }

  void _showParticipantsDialog(
    BuildContext context,
    List<SessionParticipant> participants,
  ) {
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          backgroundColor: const Color.fromARGB(255, 52, 70, 105),
          title: const Text(
            "Participants Progress",
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: participants.length,
              itemBuilder: (context, index) {
                final participant = participants[index];
                // final groupTimer = Provider.of<GroupTimerProvider>(context, listen: false); // لا حاجة لجلبها مرة أخرى هنا
                final completionPercentage = Provider.of<GroupTimerProvider>(
                  context,
                  listen: false,
                ).calculateTaskCompletionPercentage(participant);

                return ExpansionTile(
                  iconColor: Colors.white,
                  collapsedIconColor: Colors.white,
                  textColor: Colors.white,
                  collapsedTextColor: Colors.white,
                  title: Text(
                    participant.name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Status: ${participant.status}\nTasks Done: ${(completionPercentage * 100).toStringAsFixed(0)}%",
                        style: const TextStyle(color: Colors.white70),
                      ),
                      const SizedBox(height: 6),
                      LinearProgressIndicator(
                        value: completionPercentage,
                        backgroundColor: Colors.white24,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          Colors.amber,
                        ),
                        minHeight: 7,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ],
                  ),
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16.0,
                        vertical: 8.0,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "Tasks:",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          if (participant.tasks.isEmpty)
                            const Text(
                              "No tasks assigned.",
                              style: TextStyle(
                                color: Colors.white70,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ...participant.tasks.map(
                            (task) => Padding(
                              padding: const EdgeInsets.only(
                                left: 8.0,
                                top: 4.0,
                              ),
                              child: Text(
                                "- ${task.title} ${task.isDone ? '(Done)' : ''}",
                                style: TextStyle(
                                  decoration:
                                      task.isDone
                                          ? TextDecoration.lineThrough
                                          : null,
                                  color:
                                      task.isDone
                                          ? Colors.grey[400]
                                          : Colors.white,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            "Played Reward Game: ${participant.playedRewardGame ? 'Yes' : 'No'}",
                            style: const TextStyle(color: Colors.white70),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text(
                "Close",
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
   return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          image: DecorationImage(
            image: const AssetImage("image/camp.png"),
            fit: BoxFit.cover,
            colorFilter: ColorFilter.mode(
              const Color.fromRGBO(
                21,
                27,
                59,
                1,
              ).withAlpha((255 * 0.8).round()),
              BlendMode.darken,
            ),
          ),
        ),
        child: Consumer<GroupTimerProvider>(
          builder: (context, groupTimer, child) {
            final SessionParticipant currentUserParticipant = groupTimer
                .participants
                .firstWhere(
                  (p) => p.userId == _currentUserUid,
                  orElse:
                      () => SessionParticipant(
                        userId: _currentUserUid!,
                        sessionId:
                            groupTimer.currentSession?.id ??
                            '', // استخدام sessionId من الجلسة الحالية إذا وجدت
                        name:
                            FirebaseAuth.instance.currentUser?.displayName ??
                            "You",
                        tasks: [], // ابدأ بمهام فارغة حتى يتم تحميلها
                      ),
                );
            final List<SessionTask> currentUserTasks =
                currentUserParticipant.tasks.cast<SessionTask>();
            return Padding(
              padding: EdgeInsets.only(
                top:MediaQuery.of(context).padding.top + 16.0, // مسافة آمنة من الأعلى
                left: 16.0,
                right: 16.0,
                bottom: 16.0,
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        onPressed: () async {
                          if (!mounted) return;
                          Navigator.of(context).pop();
                        },
                        icon: const Icon(
                          Icons.arrow_back,
                          size: 30,
                          color: Colors.white,
                        ),
                      ),
                      if (groupTimer.isRunning) // عرض زر التقدم فقط إذا كانت الجلسة تعمل
                        TextButton.icon(
                          icon: Icon(
                            Icons.people_alt_outlined,
                            color: Colors.white,
                            size: 20,
                          ),
                          label: const Text(
                            "Participants",
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          style: TextButton.styleFrom(
                            backgroundColor: const Color.fromARGB(
                              130,
                              52,
                              70,
                              105,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                          ),
                          onPressed: () {
                            _showParticipantsDialog(
                              context,
                              groupTimer.participants,
                            );
                          },
                        ),
                      if (groupTimer.isRunning &&
                          groupTimer.currentSession?.createdBy ==
                              _currentUserUid)
                        IconButton(
                          tooltip: "End Session for All",
                          icon: Icon(
                            Icons.stop_circle_outlined,
                            color: Colors.red.shade300,
                            size: 30,
                          ),
                          onPressed: () async {
                            await groupTimer.endCurrentSession();
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 20), // تقليل المسافة
                  if (!groupTimer.isRunning &&
                      groupTimer.currentSession == null)
                    Expanded(
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.info_outline,
                              color: Colors.white70,
                              size: 50,
                            ),
                            SizedBox(height: 10),
                            Text(
                              "Session has not started or has ended.\nAsk the group admin to start a new session.",
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 18,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else ...[
                    Container(
                      padding: const EdgeInsets.all(20.0),
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: const Color.fromARGB(164, 185, 134, 31),
                        borderRadius: BorderRadius.circular(
                          25,
                        ), // زيادة دائرية الحواف
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withAlpha((255 * 0.2).round()),
                            spreadRadius: 2,
                            blurRadius: 7,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Text(
                            groupTimer.currentSession?.status == 'active'
                                ? "Time Remaining:"
                                : "Session Paused/Ended",
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.white70,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            groupTimer.remainingTimeFormatted,
                            style: const TextStyle(
                              fontSize: 60,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ), // تصغير الخط قليلاً
                          const SizedBox(height: 10),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 12,
                        horizontal: 16,
                      ),
                      decoration: BoxDecoration(
                        color: const Color.fromARGB(
                          180,
                          52,
                          70,
                          105,
                        ), // تعديل الشفافية
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: const Align(
                        alignment: Alignment.center,
                        child: Text(
                          "Your Tasks for this Session",
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Expanded(
                      child:
                          currentUserTasks.isEmpty && groupTimer.isRunning
                              ? const Center(
                                child: Text(
                                  "No tasks assigned to you for this session.",
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 16,
                                  ),
                                ),
                              )
                              : ListView.builder(
                                itemCount: currentUserTasks.length,
                                itemBuilder: (context, index) {
                                  final task = currentUserTasks[index];
                                  return Card(
                                    elevation: 3,
                                    margin: const EdgeInsets.symmetric(
                                      vertical: 6,
                                      horizontal: 2,
                                    ),
                                    color:
                                        task.isDone
                                            ? Color.fromARGB(255, 53, 71, 87)
                                            : Color.fromARGB(255, 62, 80, 115),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: ListTile(
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                            horizontal: 16,
                                            vertical: 8,
                                          ),
                                      leading: Transform.scale(
                                        scale: 1.3,
                                        child: Checkbox(
                                          activeColor: Colors.amberAccent,
                                          checkColor: Colors.black,
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              6.0,
                                            ),
                                          ),
                                          side:
                                              MaterialStateBorderSide.resolveWith(
                                                (states) => BorderSide(
                                                  width: 1.5,
                                                  color:
                                                      task.isDone
                                                          ? Colors.grey.shade600
                                                          : Colors.white70,
                                                ),
                                              ),
                                          value: task.isDone,
                                          onChanged:
                                              !groupTimer.isRunning
                                                  ? null
                                                  : (bool? value) async {
                                                    if (value == null ||!mounted) return;
                                                    await groupTimer
                                                        .updateTaskStatus(
                                                          userId:
                                                              _currentUserUid!,
                                                          task: SessionTask(
                                                            id: task.id,
                                                            title: task.title,
                                                            isDone: task.isDone,
                                                          ),
                                                          isCompleted: value,
                                                        );
                                                  },
                                        ),
                                      ),
                                      title: Text(
                                        task.title,
                                        style: TextStyle(
                                          fontSize: 17,
                                          decoration:
                                              task.isDone
                                                  ? TextDecoration.lineThrough
                                                  : null,
                                          decorationColor: Colors.grey.shade400,
                                          color:
                                              task.isDone
                                                  ? Colors.grey.shade400
                                                  : Colors.white,
                                          fontWeight:
                                              task.isDone
                                                  ? FontWeight.normal
                                                  : FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
