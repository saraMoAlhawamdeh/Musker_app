import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_application_3/AddTaskForm.dart';
import 'package:flutter_application_3/models/project.dart';
import 'package:flutter_application_3/models/projecttask.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ProjectPage extends StatefulWidget {
  final Project project;
  final VoidCallback? onDelete;

  const ProjectPage({super.key, required this.project, this.onDelete});

  @override
  State<ProjectPage> createState() => _ProjectPageState();
}

class _ProjectPageState extends State<ProjectPage> {
  late Project project;

  @override
  void initState() {
    super.initState();
    project = widget.project;
  }

  void _navigateToHome() {
    Navigator.pop(context);
  }

  double calculateProgress() {
    if (project.tasks.isEmpty) return 0;
    int doneCount = project.tasks.where((task) => task.done).length;
    return (doneCount / project.tasks.length) * 100;
  }

  Future<void> _updateProjectInFirestore() async {
    final doc = FirebaseFirestore.instance
        .collection('users')
        .doc(FirebaseAuth.instance.currentUser!.uid)
        .collection('projects')
        .doc(project.id);
    await doc.set(project.toMap());
  }

  void _showAddTaskBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      backgroundColor: const Color.fromARGB(255, 21, 27, 59),
      builder:
          (context) => Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
              left: 20,
              right: 20,
              top: 20,
            ),
            child: AddTaskForm(
              onAdd: (title, startDate) async {
                setState(() {
                  project.tasks.add(ProjectTask(title, startDate));
                });
                await _updateProjectInFirestore();
                Navigator.pop(context);
              },
            ),
          ),
    );
  }

  Widget subTask({
    required ProjectTask sub_task,
    required VoidCallback onDelete,
    required VoidCallback onToggle,
  }) {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: ListTile(
        tileColor: Color.fromARGB(201, 54, 69, 109),
        title: Text(
          sub_task.name,
          style: TextStyle(
            decoration: sub_task.done ? TextDecoration.lineThrough : null,
            color: Colors.white,
          ),
        ),
        subtitle: Text(
          DateFormat('dd/MM/yyyy').format(sub_task.dueDate),
          style: TextStyle(color: Colors.white70, fontSize: 12),
        ),
        leading: Checkbox(
          value: sub_task.done,
          onChanged: (_) async {
            onToggle();
            await _updateProjectInFirestore();
          },
          activeColor: Color(0xFFF3B312),
          checkColor: const Color.fromARGB(255, 255, 255, 255),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(6.0),
          ),
          side: const BorderSide(color: Colors.white, width: 2),
        ),
        trailing: IconButton(
          icon: Icon(
            Icons.cancel_rounded,
            color: const Color.fromARGB(155, 225, 206, 134),
          ),
          onPressed: () async {
            onDelete();
            await _updateProjectInFirestore();
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 21, 27, 59),
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(180),
        child: Material(
          elevation: 3,
          borderRadius: const BorderRadius.only(
            bottomLeft: Radius.circular(30),
            bottomRight: Radius.circular(30),
          ),
          child: ClipRRect(
            borderRadius: const BorderRadius.only(
              bottomLeft: Radius.circular(30),
              bottomRight: Radius.circular(30),
            ),
            child: AppBar(
              elevation: 10,
              leading: BackButton(
                onPressed: _navigateToHome,
                color: Colors.white,
              ),
              actions: [
                IconButton(
                  icon: const Icon(
                    Icons.delete,
                    color: Color.fromARGB(255, 255, 255, 255),
                  ),
                  onPressed: () async {
                    try {
                      // حذف المشروع من Firestore
                      await FirebaseFirestore.instance
                          .collection('users')
                          .doc(FirebaseAuth.instance.currentUser!.uid)
                          .collection('projects')
                          .doc(widget.project.id) // تأكد أن id موجود هنا
                          .delete();

                      // الرجوع للصفحة السابقة
                      Navigator.pop(context);
                    } catch (e) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Failed to delete project: $e')),
                      );
                    }
                  },
                ),
              ],

              flexibleSpace: Container(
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

                child: Container(
                  padding: const EdgeInsets.only(top: 50, left: 20, right: 20),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.start,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(left: 30.0),
                        child: Text(
                          project.title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 28,
                            fontFamily: "cairo",
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),

                      const SizedBox(height: 45),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            "Progress",
                            style: TextStyle(color: Colors.white, fontSize: 10),
                          ),
                          Text(
                            "${calculateProgress().toInt()}%",
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Container(
                        height: 10,
                        width: 355,
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.white, width: 3),
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Stack(
                          children: [
                            Container(
                              width: (calculateProgress() / 100) * 355,
                              decoration: BoxDecoration(
                                color: const Color(0xFFF3B312),
                                borderRadius: BorderRadius.circular(5),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.only(right: 20, left: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 30.0),
              child: Container(
                color: const Color.fromARGB(255, 21, 27, 59),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Project Details",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontFamily: "cairo",
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      project.description,
                      style: const TextStyle(
                        color: Color.fromARGB(193, 255, 255, 255),
                        fontSize: 12,
                        fontFamily: "cairo",
                      ),
                    ),
                    const SizedBox(height: 25),
                    Text(
                      "Due Date: ${project.dueDate != null ? DateFormat('dd/MM/yyyy').format(project.dueDate!) : 'Not Set'}",
                      style: const TextStyle(
                        color: Color.fromARGB(217, 255, 255, 255),
                        fontSize: 12,
                        fontFamily: "cairo",
                      ),
                    ),
                    const Divider(
                      indent: 1,
                      endIndent: 1,
                      height: 30,
                      color: Color.fromARGB(106, 250, 243, 243),
                    ),
                    const SizedBox(height: 5),
                  ],
                ),
              ),
            ),
            // Use Flexible to allow the list to scroll in limited space
            Flexible(
              child:
                  project.tasks.isEmpty
                      ? const Center(
                        child: Text(
                          'No Task yet',
                          style: TextStyle(
                            color: Color.fromARGB(106, 255, 255, 255),
                          ),
                        ),
                      )
                      : ListView.builder(
                        itemCount: project.tasks.length,
                        itemBuilder: (_, index) {
                          final task = project.tasks[index];
                          return subTask(
                            sub_task: task,
                            onDelete: () {
                              setState(() {
                                project.tasks.removeAt(index);
                              });
                            },
                            onToggle: () {
                              setState(() {
                                project.tasks[index].done =
                                    !project.tasks[index].done;
                              });
                            },
                          );
                        },
                      ),
            ),
            SizedBox(height: 20),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFFF3B312),
        onPressed: _showAddTaskBottomSheet,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}
