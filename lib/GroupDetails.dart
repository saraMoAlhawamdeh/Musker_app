import 'dart:core';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_application_3/join_session_page.dart';
import 'package:flutter_application_3/message.dart';
import 'package:flutter_application_3/models/GroupTimerProvider.dart';
import 'package:flutter_application_3/models/member.dart';
import 'package:provider/provider.dart';
import 'package:xen_popup_card/xen_popup_card.dart';

class GroupDetailsPage extends StatelessWidget {
  final dynamic group;
  void showJoinSessionCard(
    BuildContext context,
    String groupCode,
    String username,
  ) {
    showDialog(
      context: context,
      builder:
          (_) => Dialog(
            backgroundColor: const Color.fromARGB(0, 143, 33, 147),
            elevation: 5,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.zero, // بدون حواف دائرية
              side: BorderSide(
                color: Color.fromARGB(0, 29, 207, 44),
              ), // بدون حدود
            ),
            child: XenPopupCard(
              cardBgColor: Color.fromARGB(255, 13, 18, 45),
              body: Container(
                height: 600,
                width: double.infinity,
                child: JoinSessionPage(
                  groupCode: groupCode,
                  username: username,
                ),
              ),
            ),
          ),
    );
  }

  GroupDetailsPage({super.key, required this.group});

  @override
  Widget build(BuildContext context) {
    final username = FirebaseAuth.instance.currentUser?.displayName ?? "User";

    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(255),
        child: AppBar(
          backgroundColor: Color.fromARGB(255, 13, 18, 45),

          elevation: 10,
          leading: BackButton(color: Colors.white),
          actions: [
            IconButton(
              icon: Icon(Icons.exit_to_app, color: Colors.white),
              tooltip: 'Leave Group',
              onPressed: () async {
                final uid = FirebaseAuth.instance.currentUser!.uid;

                await FirebaseFirestore.instance
                    .collection("users")
                    .doc(uid)
                    .collection("group")
                    .doc(group.code)
                    .delete();

                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text("You left the group")));

                Navigator.pop(context, true);
              },
            ),
          ],
          flexibleSpace: ClipRRect(
            borderRadius: const BorderRadius.only(
              bottomLeft: Radius.circular(30),
              bottomRight: Radius.circular(30),
            ),
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color.fromRGBO(68, 157, 161, 1),
                    Color.fromRGBO(28, 130, 137, 1),
                  ],
                  begin: Alignment.bottomLeft,
                  end: Alignment.topCenter,
                ),
              ),
              padding: EdgeInsets.only(top: 50, left: 20, right: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  CircleAvatar(
                    radius: 42,
                    backgroundColor: Colors.white,
                    child: CircleAvatar(
                      radius: 40,
                      child: Icon(
                        Icons.group,
                        size: 40,
                        color: Color.fromRGBO(28, 130, 137, 1),
                      ),
                    ),
                  ),
                  SizedBox(height: 10),
                  Text(
                    "${group.name}",
                    style: TextStyle(
                      fontSize: 23,
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 2),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      height: 30,
                      width: 140,
                      color: Color.fromARGB(59, 255, 255, 255),
                      child: Center(
                        child: Text(
                          "Code: ${group.code}",
                          style: TextStyle(
                            fontSize: 15,
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: 5),
                  Text(
                    "${group.description}",
                    style: TextStyle(fontSize: 13, color: Colors.white),
                  ),
                  Consumer<GroupTimerProvider>(
                    builder: (context, groupTimer, _) {
                      final timeText = groupTimer.remainingTimeFormatted;
                      final memberCount = groupTimer.participants.length;

                      return Padding(
                        padding: const EdgeInsets.only(top: 4.0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.timer, color: Colors.white70, size: 20),
                            SizedBox(width: 6),
                            Text(
                              timeText,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                              ),
                            ),
                            SizedBox(width: 16),
                            Icon(Icons.group, color: Colors.white70, size: 20),
                            SizedBox(width: 6),
                            Text(
                              "$memberCount",
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: Container(
        padding: EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Consumer<GroupTimerProvider>(
                  builder: (context, groupTimer, child) {
                    final started = groupTimer.started;
                    final color =
                        !started
                            ? const Color.fromARGB(
                              255,
                              178,
                              136,
                              9,
                            ) // لون الزر لو بدأ
                            : Color.fromARGB(
                              255,
                              102,
                              113,
                              144,
                            ); // لون الزر لو ما بدأ

                    return ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: color,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        padding: EdgeInsets.symmetric(
                          horizontal: 35,
                          vertical: 15,
                        ),
                      ),
                      onPressed: () async {
                        if (!groupTimer.started) {
                          final durationFromDialog = await showDialog<Duration>(
                            context: context,
                            builder: (context) {
                              final TextEditingController controller =
                                  TextEditingController();
              
                              return AlertDialog(
                                backgroundColor: Color.fromARGB(
                                  255,
                                  19,
                                  26,
                                  65,
                                ),
                                title: Text(
                                  'Enter Focus Time',
                                  style: TextStyle(color: Colors.white),
                                ),
                                content: TextField(
                                  controller: controller,
                                  keyboardType: TextInputType.number,
                                  style: TextStyle(color: Colors.white),
                                  decoration: InputDecoration(
                                    labelText: 'Minutes',
                                    labelStyle: TextStyle(color: Colors.white),
                                    border: OutlineInputBorder(),
                                    focusedBorder: OutlineInputBorder(
                                      borderSide: BorderSide(
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                                actions: [
                                  TextButton(
                                    onPressed:
                                        () => Navigator.pop(
                                          context,
                                        ), // Dismiss dialog with null result
                                    child: Text(
                                      'Cancel',
                                      style: TextStyle(color: Colors.white),
                                    ),
                                  ),
                                  ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Color.fromARGB(
                                        255,
                                        255,
                                        193,
                                        7,
                                      ),
                                    ),
                                    onPressed: () {
                                      final int? minutes = int.tryParse(
                                        controller.text,
                                      );
                                      if (minutes != null && minutes > 0) {
                                        Navigator.pop(
                                          context,
                                          Duration(minutes: minutes),
                                        ); // Pass the duration back
                                      } else {
                                        // Optionally, show an error message to the user here
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              'Please enter a valid positive number for minutes.',
                                            ),
                                          ),
                                        );
                                      }
                                    },
                                    child: Text(
                                      'Start',
                                      style: TextStyle(
                                        color: const Color.fromARGB(
                                          255,
                                          255,
                                          255,
                                          255,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            },
                          );

                          // After the dialog is dismissed:
                          if (durationFromDialog == null) {
                            // User pressed cancel or dismissed the dialog
                            return;
                          }

                          // Assign focusDuration ONLY AFTER we have a valid duration from the dialog
                          // Use ?? to provide a default if focusDuration must be non-nullable
                          // Or ensure groupTimer.focusDuration is int? (nullable int)
                          groupTimer.focusDuration =
                              durationFromDialog
                                  .inMinutes; // Assuming focusDuration stores minutes

                          final user = FirebaseAuth.instance.currentUser!;
                          await groupTimer.startGroupSession(
                            group.code,
                            user.uid,
                            user.displayName ?? "User",
                          );
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text("A session is already running"),
                            ),
                          );
                        }
                      },
                      child: Text('Start Session'),
                    );
                  },
                ),
                SizedBox(width: 10),
                Consumer<GroupTimerProvider>(
                  builder: (context, groupTimer, child) {
                    final started = groupTimer.started;
                    final color =
                        started
                            ? const Color.fromARGB(
                              255,
                              178,
                              136,
                              9,
                            ) // لون الزر لو بدأ
                            : Color.fromARGB(255, 102, 113, 144);

                    return ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: color,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        padding: EdgeInsets.symmetric(
                          horizontal: 35,
                          vertical: 15,
                        ),
                      ),
                      onPressed: () {
                        {
                          if (groupTimer.started) {
                            showJoinSessionCard(context, group.code, username);
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text("No session is running now"),
                              ),
                            );
                          }
                        }
                        ;
                      },
                      child: Text("Join Session"),
                    );
                  },
                ),
              ],
            ),
            Expanded(
              child: DefaultTabController(
                length: 2,
                child: Column(
                  children: [
                    SizedBox(height: 20),
                    TabBar(
                      indicatorColor: Colors.amber,
                      labelColor: Colors.amber,
                      dividerColor: Color.fromARGB(14, 255, 193, 7),
                      unselectedLabelColor: Color.fromARGB(255, 218, 216, 216),
                      indicatorWeight: 5,
                      tabs: [Tab(text: 'Members'), Tab(text: 'Message')],
                    ),
                    Expanded(
                      child: TabBarView(
                        children: [Member(groupCode: group.code), Message(groupCode:group.code,)],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
