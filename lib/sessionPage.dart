import 'package:flutter/material.dart';
import 'package:flutter_application_3/game.dart';
import 'package:get/get.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'models/GroupTimerProvider.dart'; // This import is crucial for ParticipantStatus and Task

class SessionPage extends StatefulWidget {
  final String groupCode;
  const SessionPage({super.key, required this.groupCode});

  @override
  State<SessionPage> createState() => _SessionPageState();
}

class _SessionPageState extends State<SessionPage> {
  final String uid = FirebaseAuth.instance.currentUser!.uid;
  bool _rewardGameOffered = false;

  @override
  void initState() {
    super.initState();
    final groupTimer = Provider.of<GroupTimerProvider>(context, listen: false);
    groupTimer.initializeGroupSessionListeners(widget.groupCode);
    groupTimer.addListener(_checkSessionEndAndReward);
  }

  @override
  void dispose() {
    final groupTimerProvider = Provider.of<GroupTimerProvider>(
      context,
      listen: false,
    );
    groupTimerProvider.removeListener(_checkSessionEndAndReward);

    if (!groupTimerProvider.started) {
      groupTimerProvider.clearAllParticipantsTasks();
    }
    super.dispose();
  }

  void _checkSessionEndAndReward() {
    final groupTimer = Provider.of<GroupTimerProvider>(context, listen: false);
    if (!groupTimer.started && !_rewardGameOffered) {
      final currentUserUid = FirebaseAuth.instance.currentUser?.uid;
      if (currentUserUid != null) {
        final isCurrentUserQualified = groupTimer
            .qualifiedParticipantUidsForRewardGame
            .contains(currentUserUid);
        final currentUserParticipant = groupTimer.participants.firstWhere(
          (p) => p.uid == currentUserUid,
          // Explicitly cast to nullable ParticipantStatus
        );
        double completionPercentage = 0;
        int pointsToAdd = 0;

        if (currentUserParticipant != null &&
            currentUserParticipant.tasks.isNotEmpty) {
          int completedTasksCount =
              currentUserParticipant.tasks.where((task) => task.isDone).length;
          int totalTasksCount = currentUserParticipant.tasks.length;
          completionPercentage = (completedTasksCount / totalTasksCount) * 100;
          pointsToAdd =
              completionPercentage
                  .round(); // نقاط مساوية لنسبة الإنجاز (يمكن تعديلها)
        }
        final hasCurrentUserPlayedRewardGame =
            currentUserParticipant?.playedRewardGame ?? false;
        if (isCurrentUserQualified && !hasCurrentUserPlayedRewardGame) {
          setState(() {
            _rewardGameOffered = true;
            currentUserParticipant?.tasks
                .clear(); // Clear tasks for the qualified user
          });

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
                    onPressed: () {
                      groupTimer.markParticipantAsPlayedRewardGame(
                        currentUserUid,
                        pointsToAdd,
                        uid
                      );
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder:
                              (context) => DrawingGuessingGame(
                                groupId: '${widget.groupCode}',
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
                      Navigator.of(
                        context,
                      ).pop(); // back to previous page (GroupDetails)
                    },
                    child: const Text(
                      "Go Back",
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
        } else {
          showDialog(
            context: context,
            barrierDismissible: false,
            builder: (BuildContext dialogContext) {
              return AlertDialog(
                backgroundColor: const Color.fromARGB(255, 50, 65, 97),
                title: const Text(
                  "Unfortunately!",
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      "You don't qualify for the reward game. You need to complete over 50% of your tasks.",
                      style: TextStyle(color: Colors.white),
                    ),
                    const SizedBox(height: 16),
                    Image.asset("image/sad.png", height: 60),
                  ],
                ),
                actions: [
                  TextButton(
                    onPressed: () {
                      Navigator.of(dialogContext).pop();
                      Navigator.of(context).pop();
                    },
                    child: const Text(
                      "Back",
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
    }
  }

  void _showParticipantsDialog(
    BuildContext context,
    List<ParticipantStatus> participants,
  ) {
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
                final groupTimer = Provider.of<GroupTimerProvider>(
                  context,
                  listen: false,
                );
                final participant = participants[index];
                final tasks = participant.tasks;
                final completionPercentage = groupTimer
                    .calculateTaskCompletionPercentage(participant);
                return ExpansionTile(
                  collapsedTextColor: Colors.white,
                  collapsedBackgroundColor: const Color.fromARGB(
                    255,
                    52,
                    70,
                    105,
                  ),
                  collapsedIconColor: const Color.fromARGB(255, 255, 255, 255),
                  textColor: Colors.white,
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
                        "Status: ${participant.status} \nTasks Done: ${(completionPercentage * 100).toStringAsFixed(0)}%",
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
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.start,
                        children: [
                          const Text(
                            "Tasks:",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.white70,
                            ),
                          ),
                          ...tasks.map(
                            (task) => Padding(
                              padding: const EdgeInsets.only(
                                left: 8.0,
                                top: 2.0,
                              ),
                              child: Text(
                                "- ${task.title} ${task.isDone ? '(Done)' : ''}",
                                style: TextStyle(
                                  decoration:
                                      task.isDone
                                          ? TextDecoration.lineThrough
                                          : null,
                                  color:
                                      task.isDone ? Colors.grey : Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "Played Reward Game: ${participant.playedRewardGame ? 'Yes' : 'No'}",
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ],
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
              },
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
              Color.fromRGBO(21, 27, 59, 1).withOpacity(0.8), // Adjust opacity as needed
              BlendMode.darken,
            ),
          ),
        ),
        child: Consumer<GroupTimerProvider>(
          builder: (context, groupTimer, child) {
            final currentUserParticipant = groupTimer.participants.firstWhere(
              (p) => p.uid == uid,
              orElse:
                  () => ParticipantStatus(
                    // Make sure this uses the ParticipantStatus from GroupTimerProvider.dart
                    uid: uid,
                    name: "Loading...",
                    status: "N/A",
                    progress: 0.0,
                    points: 0,
                    tasks: [],
                    playedRewardGame: false,
                  ),
            );
            final currentUserTasks = currentUserParticipant.tasks;
            return Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(
                          Icons.arrow_back,
                          size: 25,
                          color: Colors.white,
                        ),
                      ),
                      TextButton(
                        style: TextButton.styleFrom(
                          backgroundColor: const Color.fromARGB(
                            106,
                            52,
                            70,
                            105,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                        onPressed: () {
                          _showParticipantsDialog(
                            context,
                            groupTimer.participants,
                          );
                        },
                        child: const Text(
                          "participants progress",
                          style: TextStyle(
                            fontSize: 20,
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () {},
                        icon: const Icon(
                          Icons.timer_outlined,
                          size: 25,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 30),
                  // 1. Timer Section
                  Container(
                    padding: const EdgeInsets.all(20.0),
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: const Color.fromARGB(164, 185, 134, 31),
                      borderRadius: BorderRadius.circular(15),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withAlpha((0.2 * 255).toInt()),
                          spreadRadius: 2,
                          blurRadius: 7,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        const Text(
                          "Time Remaining:",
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
                            fontSize: 70,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                    ),
                  ),
                  const SizedBox(height: 25),
                  Container(
                    decoration: BoxDecoration(
                      color: const Color.fromARGB(255, 52, 70, 105),
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          spreadRadius: 2,
                          blurRadius: 7,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: const Padding(
                      padding: EdgeInsets.all(8.0),
                      child: Align(
                        alignment: Alignment.center,
                        child: Text(
                          "Your Tasks",
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Color.fromARGB(255, 255, 255, 255),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: ListView.builder(
                      itemCount: currentUserTasks.length,
                      itemBuilder: (context, index) {
                        final task = currentUserTasks[index];
                        return Card(
                          elevation: 2,
                          color: const Color.fromARGB(255, 52, 70, 105),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: ListTile(
                            leading: Transform.scale(
                              scale: 1.5,
                              child: Checkbox(
                                activeColor: Colors.amber,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10.0),
                                ),
                                side: MaterialStateBorderSide.resolveWith(
                                  (states) => const BorderSide(
                                    width: 2.0,
                                    color: Color.fromARGB(255, 255, 255, 255),
                                  ),
                                ),
                                value: task.isDone,
                                onChanged: (bool? value) async {
                                  await groupTimer.toggleTaskCompletion(
                                    participantUid: uid,
                                    task: task,
                                    isCompleted: value!,
                                  );
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        "Task '${task.title}' updated.",
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                            title: Text(
                              task.title,
                              style: TextStyle(
                                decoration:
                                    task.isDone
                                        ? TextDecoration.lineThrough
                                        : null,
                                color:
                                    task.isDone
                                        ? const Color.fromARGB(
                                          112,
                                          255,
                                          255,
                                          255,
                                        )
                                        : const Color.fromARGB(
                                          255,
                                          255,
                                          255,
                                          255,
                                        ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
