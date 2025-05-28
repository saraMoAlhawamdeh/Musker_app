import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_application_3/DatePicker.dart';
import 'package:flutter_application_3/time_Cus.dart';
import 'package:flutter_application_3/ui/ui/button_new_task.dart';
import 'package:flutter_application_3/ui/ui/widgets/AddDailyTask.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'models/task.dart';

class AddTaskPage extends StatefulWidget {
  const AddTaskPage({super.key});

  @override
  State<AddTaskPage> createState() => _AddTaskPageState();
}

class _AddTaskPageState extends State<AddTaskPage> {
  Future<void> addTask(Task task) async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final docRef =
        FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('tasks')
            .doc();

    final taskWithId = Task(
      id: docRef.id,
      title: task.title,
      note: task.note,
      date: task.date,
      sTime: task.sTime,
      eTime: task.eTime,
    );

    await docRef.set(taskWithId.toMap());
  }

  TimeOfDay _parseTime(String timeString) {
    final format = DateFormat.jm();
    final dateTime = format.parse(timeString);
    return TimeOfDay.fromDateTime(dateTime);
  }

  DateTime _selectedDate = DateTime.now();

  @override
  Widget build(BuildContext context) {
    Stream<List<Task>> getTasksForSelectedDate(DateTime _selectedDate) {
      final uid = FirebaseAuth.instance.currentUser!.uid;
      return FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('tasks')
          .snapshots()
          .map((snapshot) {
            List<Task> allTasks =
                snapshot.docs
                    .map((doc) => Task.fromFirestore(doc.data(), doc.id))
                    .toList();

            return allTasks
                .where(
                  (task) =>
                      task.date?.year == _selectedDate.year &&
                      task.date?.month == _selectedDate.month &&
                      task.date?.day == _selectedDate.day,
                )
                .toList()
              ..sort(
                (a, b) =>
                    a.sTime!.hour.compareTo(b.sTime!.hour) != 0
                        ? a.sTime!.hour.compareTo(b.sTime!.hour)
                        : a.sTime!.minute.compareTo(b.sTime!.minute),
              );
          });
    }

    return Scaffold(
      body: Container(
        color: const Color.fromRGBO(21, 27, 59, 1),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: Column(
          children: [
            Container(
              color: const Color.fromRGBO(21, 27, 59, 1),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            DateFormat.yMMMMd().format(DateTime.now()),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const Text(
                            "Today",
                            style: TextStyle(color: Colors.white, fontSize: 12),
                          ),
                        ],
                      ),
                      const Spacer(),
                      AddButton(
                        lable: "Add Task",
                        onTap: () async {
                          final result = await Get.to(() => AddtaskpageNew());

                          if (result != null) {
                            final uid = FirebaseAuth.instance.currentUser!.uid;
                            final taskRef =
                                FirebaseFirestore.instance
                                    .collection('users')
                                    .doc(uid)
                                    .collection('tasks')
                                    .doc(); 

                            final newTask = Task(
                              id: taskRef.id,
                              title: result["title"],
                              note: result["note"],
                              date: DateFormat(
                                'dd/MM/yyyy',
                              ).parse(result["date"]),
                              sTime: _parseTime(result["stime"]),
                              eTime: _parseTime(result["etime"]),
                            );

                          
                            await taskRef.set(newTask.toMap());
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Datepicker(
                    onDateChange: (date) {
                      setState(() {
                        _selectedDate = date;
                      });
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),
            Expanded(
              child: StreamBuilder<List<Task>>(
                stream: getTasksForSelectedDate(_selectedDate),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Center(child: CircularProgressIndicator());
                  }

                  final tasksForSelectedDate = snapshot.data ?? [];

                  if (tasksForSelectedDate.isEmpty) {
                    return Center(
                      child: Text(
                        'No Task Today',
                        style: TextStyle(
                          color: const Color.fromARGB(106, 255, 255, 255),
                        ),
                      ),
                    );
                  }

                  return CustomScrollView(
                    slivers: [
                      SliverList(
                        delegate: SliverChildBuilderDelegate((_, index) {
                          return TimeLine(
                            tasksForSelectedDate[index],
                            onDelete: () {
                              FirebaseFirestore.instance
                                  .collection('users')
                                  .doc(FirebaseAuth.instance.currentUser!.uid)
                                  .collection('tasks')
                                  .doc(tasksForSelectedDate[index].id)
                                  .delete();
                            },
                          );
                        }, childCount: tasksForSelectedDate.length),
                      ),
                      SliverToBoxAdapter(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: 8.0,
                              horizontal: 1.0,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.flag_circle,
                                  color: Color(0xFF318A8F),
                                  size: 40,
                                ),
                                SizedBox(width: 2),
                                Text(
                                  "----- Goal achieved!",
                                  style: TextStyle(
                                    color: const Color.fromARGB(
                                      55,
                                      255,
                                      255,
                                      255,
                                    ),
                                    fontWeight: FontWeight.bold,
                                    fontSize: 18,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
