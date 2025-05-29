import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_application_3/GroupTimerProvider.dart';
import 'package:flutter_application_3/sessionPage.dart';
import 'package:flutter_application_3/sessionTaskModul.dart';
import 'package:provider/provider.dart';

class JoinSessionPage extends StatefulWidget {
  final String groupCode;
  final String username;
  final dynamic sessionId;

  const JoinSessionPage({
    super.key,
    required this.groupCode,
    required this.sessionId,
    required this.username,
  });

  @override
  State<JoinSessionPage> createState() => _JoinSessionPageState();
}

class _JoinSessionPageState extends State<JoinSessionPage> {
  final TextEditingController _taskController = TextEditingController();
  final List<String> taskList = [];
  final uid = FirebaseAuth.instance.currentUser!.uid;
  bool _isJoining = false;

  @override
  void dispose() {
    _taskController.dispose();
    super.dispose();
  }


  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor:
            isError ? const Color.fromARGB(255, 100, 27, 22) : null,
      ),
    );
  }

  Future<void> _joinSession(GroupTimerProvider groupTimer) async {
     if (taskList.isEmpty) { // taskList هي List<String> لديكِ حالياً
    _showSnackBar(
      "Please add at least one task to join the session.",
      isError: true,
    );
    return;
  }
  final groupTimer = Provider.of<GroupTimerProvider>(context, listen: false);
  final User? currentUser = FirebaseAuth.instance.currentUser;

  if (currentUser == null) {
    _showSnackBar("You need to be logged in to join.", isError: true);
    return;
  }  if (widget.sessionId == null || (widget.sessionId is String && widget.sessionId.isEmpty)) {
      _showSnackBar("Session ID is missing. Cannot join.", isError: true);
      return;
  }
  final String currentSessionId = widget.sessionId.toString(); // التأكد من أنه String
  List<SessionTask> tasksToJoinWith = taskList.map((title) {
    return SessionTask(
      id: DateTime.now().millisecondsSinceEpoch.toString() + title.hashCode.toString(), 
      title: title,
      isDone: false,
    );
  }).toList();

  print("JoinSessionPage: Attempting to join session. GroupId (groupCode): '${widget.groupCode}', SessionId: '$currentSessionId', User: '${currentUser.uid}', Tasks: ${tasksToJoinWith.map((t)=>t.toMap()).toList()}");

  setState(() => _isJoining = true);

  try {
    await groupTimer.joinSession(
      context: context,
      groupId: widget.groupCode,     // هذا يجب أن يكون الـ ID الفعلي للمجموعة من Firestore
      sessionId: currentSessionId,   // ID الجلسة النشطة
      userId: currentUser.uid,
      username: widget.username,   // أو currentUser.displayName إذا كان محدثاً
      tasks: tasksToJoinWith,
    );

    if (!mounted) return; // تحقق بعد العملية غير المتزامنة

    _showSnackBar("Successfully joined the session!"); // رسالة نجاح
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => SessionPage(
          groupCode: widget.groupCode, // تمرير groupId
          sessionId: currentSessionId, // تمرير sessionId
        ),
      ),
    );

  } catch (e) {
    if (!mounted) return;
    print("JoinSessionPage: Error joining session: $e");
    _showSnackBar("Failed to join session: ${e.toString().replaceFirst("Exception: ", "")}", isError: true);
  } finally {
    if (mounted) {
      setState(() => _isJoining = false);
    }
  }
}


  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color.fromARGB(255, 13, 18, 45), // Background color
      child: Padding(
        padding: const EdgeInsets.all(0.0),
        child: Column(
          children: [
            Text(
              "Session Tasks",
              style: TextStyle(
                color: Colors.white,
                fontSize: 30,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 20), // Spacing between title and input field
            Stack(
              alignment:
                  Alignment
                      .centerRight, // Changed alignment for better positioning of add button
              children: [
                TextField(
                  controller: _taskController,
                  cursorColor: Colors.white,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: "Task Title",
                    labelStyle: const TextStyle(color: Colors.white),
                    hintStyle: const TextStyle(color: Colors.white70),
                    enabledBorder: OutlineInputBorder(
                      borderSide: const BorderSide(color: Colors.white),
                      borderRadius: BorderRadius.circular(25.0),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderSide: const BorderSide(
                        color: Colors.amber,
                        width: 2,
                      ),
                      borderRadius: BorderRadius.circular(25.0),
                    ),
                  ),
                ),
                Positioned(
                  right: 0,
                  child: IconButton(
                    icon: const Icon(
                      Icons.add_circle,
                      size: 40,
                      color: Colors.white70,
                    ),
                    onPressed: () {
                      final task = _taskController.text.trim();
                      if (task.isNotEmpty) {
                        setState(() {
                          taskList.add(task);
                          _taskController.clear();
                        });
                      }
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Expanded(
              child: Scrollbar(
                thumbVisibility: true,
                child:
                    taskList.isNotEmpty
                        ? ListView.builder(
                          itemCount: taskList.length,
                          itemBuilder: (context, index) {
                            return Card(
                              color: Color.fromARGB(201, 54, 69, 109),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              margin: const EdgeInsets.symmetric(vertical: 2),
                              child: ListTile(
                                leading: Text(
                                  "${index + 1}.",
                                  style: const TextStyle(
                                    color: Colors.amber,
                                    fontSize: 30,
                                  ),
                                ),
                                title: Text(
                                  taskList[index],
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 18,
                                  ),
                                ),
                                trailing: Padding(
                                  padding: const EdgeInsets.only(bottom: 0.0),
                                  child: IconButton(
                                    icon: const Icon(
                                      Icons.cancel,
                                      color: Color.fromARGB(154, 134, 127, 127),
                                    ),
                                    onPressed: () {
                                      setState(() {
                                        taskList.removeAt(index);
                                      });
                                    },
                                  ),
                                ),
                              ),
                            );
                          },
                        )
                        : SingleChildScrollView(
                          child: Padding(
                            padding: EdgeInsets.all(30.0),
                            child: Center(
                              child: Text(
                                "Enter at least one task to join session",
                                style: TextStyle(
                                  color: Color.fromARGB(143, 255, 255, 255),
                                  fontSize: 20,
                                ),
                              ),
                            ),
                          ),
                        ),
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed:
                  _isJoining
                      ? null
                      : () => _joinSession(
                        Provider.of<GroupTimerProvider>(context, listen: false),
                      ), 
                      
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color.fromARGB(255, 178, 136, 9),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 50,
                  vertical: 15,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
              ),
              child:
                  _isJoining
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text("Join Now"),
            ),
          ],
        ),
      ),
    );
  }
}
