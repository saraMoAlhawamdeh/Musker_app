// In GroupDetails.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_application_3/ChatRepository.dart';
import 'package:flutter_application_3/GroupRepository.dart';
import 'package:flutter_application_3/GroupTimerProvider.dart';
import 'package:flutter_application_3/models/ChatModel.dart';
import 'package:flutter_application_3/models/GroupModel.dart';
import 'package:flutter_application_3/join_session_page.dart';
import 'package:flutter_application_3/message.dart'; // افترض أنه تم تحديثه أو أنه عام
import 'package:flutter_application_3/sessionPage.dart';
import 'package:provider/provider.dart';
import 'package:xen_popup_card/xen_popup_card.dart';

class GroupDetailsPage extends StatefulWidget {
  final Group group;
  const GroupDetailsPage({super.key, required this.group});
  @override
  State<GroupDetailsPage> createState() => _GroupDetailsPageState();
}

class _GroupDetailsPageState extends State<GroupDetailsPage> {
  late final GroupRepository _groupRepository;
  @override
  void initState() {
    super.initState();
    _groupRepository = GroupRepository(FirebaseFirestore.instance);
  }

  void _showJoinSessionCard(
    BuildContext context,
    String groupCode,
    String newSessionId,
    String username,
  ) {
    print(
      "GroupDetailsPage: _showJoinSessionCard CALLED for groupId:  sessionId: ${newSessionId}",
    );
    showDialog(
      context: context,
      builder:
          (_) => Dialog(
            backgroundColor: const Color.fromARGB(0, 143, 33, 147),
            elevation: 5,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.zero,
              side: BorderSide(color: Color.fromARGB(0, 29, 207, 44)),
            ),
            child: XenPopupCard(
              cardBgColor: Color.fromARGB(255, 13, 18, 45),
              body: Container(
                height: 600, // يمكنك تعديل الارتفاع حسب الحاجة
                width: double.infinity, // يمكنك تعديل العرض حسب الحاجة
                child: JoinSessionPage(
                  groupCode:
                      groupCode, // أو widget.group.id إذا كانت JoinSessionPage تتوقع groupId
                  username: username,
                  sessionId: newSessionId,
                ),
              ),
            ),
          ),
    );
  }

  Future<void> _handleLeaveGroup() async {
    final bool? confirmLeave = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Leave Group'),
            content: Text(
              'Are you sure you want to leave "${widget.group.name}"?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Leave', style: TextStyle(color: Colors.red)),
              ),
            ],
          ),
    );

    if (confirmLeave == true) {
      // إظهار مؤشر تحميل
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(child: CircularProgressIndicator()),
      );
      bool success = await _groupRepository.leaveGroup(widget.group.id);
      Navigator.pop(context); // إخفاء مؤشر التحميل

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("You have left '${widget.group.name}'.")),
        );
        // العودة إلى الصفحة السابقة وإعلامها بضرورة التحديث (إذا كانت group_page تستمع)
        // Navigator.pop(context, true); // تم إزالته من group_page لأنه يستخدم Stream
        Navigator.pop(context); // فقط العودة
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Failed to leave group. Please try again."),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final username = FirebaseAuth.instance.currentUser?.displayName ?? "User";
    // final groupTimerProvider = Provider.of<GroupTimerProvider>(context); // يمكن الوصول إليه عند الحاجة

    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(255), // يمكن تعديل الارتفاع
        child: AppBar(
          backgroundColor: const Color.fromARGB(255, 13, 18, 45),
          elevation: 10,
          leading: BackButton(
            color: Colors.white,
            onPressed: () => Navigator.pop(context),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.exit_to_app, color: Colors.white),
              tooltip: 'Leave Group',
              onPressed: _handleLeaveGroup,
            ),
          ],
          flexibleSpace: ClipRRect(
            borderRadius: const BorderRadius.only(
              bottomLeft: Radius.circular(30),
              bottomRight: Radius.circular(30),
            ),
            child: Container(
              height: 300, // ارتفاع الهيدر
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
              padding: const EdgeInsets.only(
                top: 40,
                left: 20,
                right: 20,
                bottom: 20,
              ), // إضافة padding سفلي
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center, // توسيط المحتوى
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const CircleAvatar(
                    radius: 42,
                    backgroundColor: Colors.white,
                    child: CircleAvatar(
                      radius: 40,
                      backgroundColor: Color.fromRGBO(28, 130, 137, 1),
                      child: Icon(
                        Icons.group,
                        size: 40,
                        color: Colors.white, // تغيير لون الأيقونة للتباين
                      ),
                    ),
                  ),
                  Text(
                    widget
                        .group
                        .name, // استخدام widget.group للوصول إلى بيانات المجموعة
                    style: const TextStyle(
                      fontSize: 23,
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 2),
                  if (widget.group.groupCode != null &&
                      widget.group.groupCode!.isNotEmpty)
                    GestureDetector(
                      onTap: () {
                        Clipboard.setData(
                          ClipboardData(text: widget.group.groupCode!),
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text("Group code copied!")),
                        );
                      },
                      child: Chip(
                        label: Text(
                          "Code: ${widget.group.groupCode}",
                          style: const TextStyle(
                            fontSize: 14, // تصغير الخط قليلاً
                            color: Color.fromARGB(81, 24, 8, 8),
                            // fontWeight: FontWeight.bold,
                          ),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                      ),
                    ),
                  const SizedBox(height: 5),
                  Text(
                    widget.group.description.isNotEmpty
                        ? widget.group.description
                        : "No description.",
                    style: const TextStyle(fontSize: 13, color: Colors.white70),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Consumer<GroupTimerProvider>(
                    builder: (context, groupTimer, _) {
                      final timeText = groupTimer
                          .getRemainingTimeFormattedForGroup(
                            widget.group.id,
                          ); // دالة افتراضية
                      final memberCount = groupTimer
                          .getParticipantCountForGroup(
                            widget.group.id,
                          ); // دالة افتراضية
                      return Padding(
                        padding: const EdgeInsets.only(
                          top: 8.0,
                        ), // زيادة المسافة العلوية
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.timer,
                              color: Colors.white70,
                              size: 18,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              timeText, // يجب أن يأتي من Provider بناءً على group.id
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(width: 16),
                            const Icon(
                              Icons.group_work,
                              color: Colors.white70,
                              size: 18,
                            ), // تغيير الأيقونة
                            const SizedBox(width: 4),
                            Text(
                              "$memberCount Members", // يجب أن يأتي من Provider بناءً على group.id
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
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
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              mainAxisAlignment:
                  MainAxisAlignment.spaceEvenly, // توزيع أفضل للأزرار
              children: [
                Consumer<GroupTimerProvider>(
                  builder: (context, groupTimer, child) {
                    final bool isSessionActiveForThisGroup = groupTimer
                        .isSessionActive(widget.group.id);
                    final color =
                        !isSessionActiveForThisGroup
                            ? const Color.fromARGB(255, 178, 136, 9)
                            : const Color.fromARGB(
                              190,
                              167,
                              165,
                              165,
                            ); // لون مختلف إذا كانت الجلسة نشطة
                    return ElevatedButton.icon(
                      label: const Text('Start Session'),
                      style: ElevatedButton.styleFrom(
                        iconColor: Colors.white,
                        backgroundColor: color,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 28,
                          vertical: 14,
                        ),
                      ),
                      onPressed:
                          isSessionActiveForThisGroup
                              ? null
                              : () async {
                                final User? currentUser =
                                    FirebaseAuth.instance.currentUser;
                                if (currentUser == null) {
                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          "You must be logged in to start a session.",
                                        ),
                                      ),
                                    );
                                  }
                                  return;
                                }
                                final Duration?
                                durationFromDialog = await showDialog<Duration>(
                                  context: context,
                                  builder: (BuildContext dialogContext) {
                                    final TextEditingController
                                    minutesController = TextEditingController();
                                    return AlertDialog(
                                      backgroundColor: const Color.fromARGB(
                                        255,
                                        19,
                                        26,
                                        65,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(15),
                                      ),
                                      title: const Text(
                                        'Enter Focus Time',
                                        style: TextStyle(color: Colors.white),
                                      ),
                                      content: TextField(
                                        controller: minutesController,
                                        keyboardType: TextInputType.number,
                                        style: const TextStyle(
                                          color: Colors.white,
                                        ),
                                        decoration: InputDecoration(
                                          labelText: 'Minutes',
                                          labelStyle: const TextStyle(
                                            color: Colors.white70,
                                          ),
                                          enabledBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                            borderSide: const BorderSide(
                                              color: Colors.white54,
                                            ),
                                          ),
                                          focusedBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                            borderSide: const BorderSide(
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                      ),
                                      actions: <Widget>[
                                        TextButton(
                                          child: const Text(
                                            'Cancel',
                                            style: TextStyle(
                                              color: Colors.white70,
                                            ),
                                          ),
                                          onPressed: () {
                                            Navigator.of(
                                              dialogContext,
                                            ).pop(); // إغلاق مربع الحوار بدون قيمة (يرجع null)
                                          },
                                        ),
                                        ElevatedButton(
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor:
                                                const Color.fromARGB(
                                                  255,
                                                  255,
                                                  193,
                                                  7,
                                                ),
                                            foregroundColor: Colors.black87,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                          ),
                                          child: const Text('Start'),
                                          onPressed: () {
                                            final int? minutes = int.tryParse(
                                              minutesController.text.trim(),
                                            );
                                            if (minutes != null &&
                                                minutes > 0) {
                                              Navigator.of(dialogContext).pop(
                                                Duration(minutes: minutes),
                                              ); // إرجاع المدة
                                            } else {
                                              ScaffoldMessenger.of(
                                                dialogContext,
                                              ).showSnackBar(
                                                const SnackBar(
                                                  content: Text(
                                                    'Please enter a valid number of minutes.',
                                                  ),
                                                ),
                                              );
                                            }
                                          },
                                        ),
                                      ],
                                    );
                                  },
                                );

                                if (durationFromDialog != null) {
                                  if (!mounted) return;
                                  showDialog(
                                    context:
                                        context, // استخدم context الأصلي للصفحة
                                    barrierDismissible: false,
                                    builder: (BuildContext loadingContext) {
                                      return const Center(
                                        child: CircularProgressIndicator(
                                          color: Colors.white,
                                        ),
                                      );
                                    },
                                  );

                                  try {
                                    final String? newSessionId =
                                        await Provider.of<GroupTimerProvider>(
                                          context,
                                          listen: false,
                                        ).startGroupSession(
                                          groupId: widget.group.id,
                                          userId: currentUser.uid,
                                          duration: durationFromDialog,
                                        );
                                    if (!mounted) return;
                                    Navigator.pop(context);
                                    if (newSessionId != null) {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            'Session started for ${durationFromDialog.inMinutes} minutes!',
                                          ),
                                        ),
                                      );
                                      /*Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder:
                                              (context) => SessionPage(
                                                groupCode:widget.group.id, 
                                                sessionId:
                                                    newSessionId,
                                              ),
                                        ),
                                      );*/
                                    } else {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'Failed to get session ID after starting. Session might not have started.',
                                          ),
                                        ),
                                      );
                                    }
                                  } catch (e) {
                                    if (!mounted) return;
                                    Navigator.pop(
                                      context,
                                    ); // إخفاء مؤشر التحميل في حالة الخطأ
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Failed to start session: ${e.toString()}',
                                        ),
                                      ),
                                    );
                                  }
                                }
                              },
                      icon: const Icon(Icons.play_circle_fill),
                    ); // تأكدي من وجود الأيقونة إذا كان ElevatedButton.icon
                  },
                ),
                Consumer<GroupTimerProvider>(
                  builder: (context, groupTimer, child) {
                    final bool isSessionActiveForThisGroup = groupTimer
                        .isSessionActive(widget.group.id);
                    final color =
                        isSessionActiveForThisGroup
                            ? const Color.fromARGB(255, 178, 136, 9)
                            : const Color.fromARGB(
                              190,
                              167,
                              165,
                              165,
                            ); // لون مختلف إذا كانت الجلسة نشطة

                    return ElevatedButton.icon(
                      icon: const Icon(Icons.login),

                      label: const Text("Join Session"),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: color,

                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 28,
                          vertical: 14,
                        ),
                      ),
                      onPressed: () {
                        // إذا كانت هناك جلسة نشطة، احصل على الـ ID الخاص بها
                        final String? activeSessionId =
                            groupTimer.currentSession?.id;

                        if (activeSessionId != null) {
                          print(
                            "GroupDetailsPage: Showing JoinSessionCard for groupId: ${widget.group.id}, sessionId: $activeSessionId",
                          );
                          _showJoinSessionCard(
                            // استدعاء الدالة بعد التأكد من وجود جلسة نشطة
                            context,
                            widget.group.id, // ID المجموعة
                            activeSessionId, // ID الجلسة النشطة الحالية
                            username, // اسم المستخدم الحالي
                          );
                        } else {
                          // هذا لا يفترض أن يحدث إذا كان canJoinExistingSession صحيحاً، ولكنه تحقق إضافي
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                "Could not find active session ID to join.",
                              ),
                            ),
                          );
                        }
                      },
                    );
                  },
                ),
              ],
            ),
            Expanded(
              child: DefaultTabController(
                length: 2, // عدد التبويبات
                child: Column(
                  children: [
                    const SizedBox(height: 20),
                    const TabBar(
                      indicatorColor: Colors.amber,
                      labelColor: Colors.amber,
                      dividerColor: Color.fromARGB(255, 255, 255, 255),
                      unselectedLabelColor: Color.fromARGB(255, 218, 216, 216),
                      indicatorWeight: 5,
                      tabs: [Tab(text: 'Members'), Tab(text: 'Chat')],
                    ),
                    Expanded(
                      child: TabBarView(
                        children: [
                          MemberWidget(
                            groupId: widget.group.id,
                          ), // افترض أن Member تم تحديثه ليكون MemberWidget
                          ChatWidget(
                            groupId: widget.group.id,
                          ), // افترض أن Message تم تحديثه ليكون ChatWidget
                        ],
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

class MemberWidget extends StatelessWidget {
  final String groupId;
  const MemberWidget({super.key, required this.groupId});

  @override
  Widget build(BuildContext context) {
    final groupRepository = GroupRepository(FirebaseFirestore.instance);
    return StreamBuilder<List<GroupMember>>(
      stream: groupRepository.getGroupMembers(groupId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const Center(
            child: Text(
              "No members yet.",
              style: TextStyle(color: Colors.white54),
            ),
          );
        }
        final members = snapshot.data!;
                final sortedMembers = List<GroupMember>.from(members);
        sortedMembers.sort((a, b) => b.points.compareTo(a.points)); // b.points.compareTo(a.points) للترتيب التنازلي

        return ListView.builder(
          itemCount: members.length,
          itemBuilder: (context, index) {
            final member = sortedMembers[index];
            return Padding(
              padding: const EdgeInsets.all(6.0),
              child: ListTile(
                tileColor: Color.fromARGB(201, 54, 69, 109),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                leading: Icon(Icons.person, color: Colors.white, size: 40),

                title: Text(
                  member.name,
                  style: const TextStyle(color: Colors.white),
                ),
                subtitle: Text(
                  "Points: ${member.points}",
                  style: const TextStyle(color: Colors.white70),
                ),
                trailing:
                    member.isAdmin
                        ? Text('Admin', style: TextStyle(color: Colors.white))
                        : null,
              ),
            );
          },
        );
      },
    );
  }
}

class ChatWidget extends StatelessWidget {
  final String groupId;
  const ChatWidget({super.key, required this.groupId});

  @override
  Widget build(BuildContext context) {
    final chatRepository = ChatRepository(FirebaseFirestore.instance);
    final TextEditingController messageController = TextEditingController();
    final User? currentUser = FirebaseAuth.instance.currentUser;

    return Column(
      children: [
        Expanded(
          child: StreamBuilder<List<GroupMessage>>(
            // استخدم GroupMessage المحدث
            stream: chatRepository.getGroupMessages(groupId),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return const Center(
                  child: Text(
                    "No messages yet. Start chatting!",
                    style: TextStyle(color: Colors.white54),
                  ),
                );
              }
              final messages = snapshot.data!;
              return ListView.builder(
                reverse: true, // لعرض أحدث الرسائل في الأسفل
                itemCount: messages.length,
                itemBuilder: (context, index) {
                  final message = messages[index];
                  final bool isMe = message.senderId == currentUser?.uid;
                  return Align(
                    alignment:
                        isMe ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.symmetric(
                        vertical: 4,
                        horizontal: 8,
                      ),
                      padding: const EdgeInsets.symmetric(
                        vertical: 10,
                        horizontal: 14,
                      ),
                      decoration: BoxDecoration(
                        color:
                            isMe
                                ? Theme.of(
                                  context,
                                ).primaryColor.withOpacity(0.8)
                                : Colors.grey.shade700,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        message.content,
                        style: const TextStyle(color: Colors.white),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
        if (currentUser != null)
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: messageController,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: "Type a message...",
                      hintStyle: TextStyle(
                        color: Colors.white.withOpacity(0.7),
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(25),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: Colors.white.withOpacity(0.1),
                    ),
                    onSubmitted:
                        (value) => _sendMessage(
                          chatRepository,
                          value,
                          groupId,
                          currentUser.uid,
                          messageController,
                        ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.send, color: Colors.amber),
                  onPressed:
                      () => _sendMessage(
                        chatRepository,
                        messageController.text,
                        groupId,
                        currentUser.uid,
                        messageController,
                      ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  void _sendMessage(
    ChatRepository repo,
    String content,
    String groupId,
    String senderId,
    TextEditingController controller,
  ) {
    if (content.trim().isNotEmpty) {
      final message = GroupMessage(
        // استخدم GroupMessage المحدث
        id: '', // سيتم تجاهله أو يمكن توليده بواسطة Firestore إذا كنت تستخدم add()
        groupId: groupId,
        senderId: senderId,
        content: content.trim(),
        timestamp: Timestamp.now(), // استخدم Timestamp
        type: 'text',
      );
      repo.sendMessage(message);
      controller.clear();
    }
  }
}
