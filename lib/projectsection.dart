import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_application_3/models/project.dart';
import 'package:flutter_application_3/models/projecttask.dart';
import 'package:flutter_application_3/new_porject.dart';
import 'package:flutter_application_3/projectDetail.dart';
import 'package:intl/intl.dart';

class Projectsection extends StatefulWidget {
  const Projectsection({super.key});

  @override
  State<Projectsection> createState() => _ProjectsectionState();
}

class _ProjectsectionState extends State<Projectsection> {
  @override
  void initState() {
    super.initState();
  }

  void _navigateToAddProject() async {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => AddProjectPage()),
    );
  }

  void _navigateToProjectDetail(Project project) async {
    await Navigator.push(
      context,
      PageRouteBuilder(
        transitionDuration: Duration(milliseconds: 50),
        pageBuilder:
            (context, animation, secondaryAnimation) =>
                ProjectPage(project: project),
      ),
    );
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;
    final uid = FirebaseAuth.instance.currentUser!.uid;

    return StreamBuilder<QuerySnapshot>(
      stream:
          FirebaseFirestore.instance
              .collection('users')
              .doc(uid)
              .collection('projects')
              .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return Container(
            width: screenWidth * 0.55,
            height: screenHeight * 0.35,
            margin: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF318A8F), Color(0xFF1C8289)],
                begin: Alignment.bottomLeft,
                end: Alignment.topCenter,
              ),
              borderRadius: BorderRadius.circular(25),
            ),
            child: Center(
              child: IconButton(
                icon: const Icon(Icons.add, color: Colors.white),
                onPressed: _navigateToAddProject,
                iconSize: screenWidth * 0.15,
              ),
            ),
          );
        }
        ;

        final projectDocs = snapshot.data!.docs;
        return ListView.builder(
          scrollDirection: Axis.horizontal,
          itemCount: projectDocs.length + 1,
          itemBuilder: (context, index) {
            if (index == projectDocs.length) {
              return Container(
                width: screenWidth * 0.55,
                height: screenHeight * 0.35,
                margin: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF318A8F), Color(0xFF1C8289)],
                    begin: Alignment.bottomLeft,
                    end: Alignment.topCenter,
                  ),
                  borderRadius: BorderRadius.circular(25),
                ),
                child: Center(
                  child: IconButton(
                    icon: const Icon(Icons.add, color: Colors.white),
                    onPressed: _navigateToAddProject,
                    iconSize: screenWidth * 0.15,
                  ),
                ),
              );
            }

            final project = Project.fromFirestore(
              projectDocs[index].id,
              projectDocs[index].data() as Map<String, dynamic>,
            );

            return GestureDetector(
              onTap: () => _navigateToProjectDetail(project),
              child: Container(
                width: screenWidth * 0.55,
                height: screenHeight * 0.15,
                margin: const EdgeInsets.symmetric(horizontal: 6),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF318A8F), Color(0xFF1C8289)],
                    begin: Alignment.bottomLeft,
                    end: Alignment.topCenter,
                  ),
                  borderRadius: BorderRadius.circular(25),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        project.title,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: screenWidth * 0.06,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        project.description,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: screenWidth * 0.03,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            "Progress",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: screenWidth * 0.03,
                            ),
                          ),
                          Text(
                            "${project.progress.toStringAsFixed(0)}%",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: screenWidth * 0.03,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Container(
                        height: screenHeight * 0.015,
                        width: screenWidth * 0.45,
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.white, width: 3),
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Stack(
                          children: [
                            Container(
                              width:
                                  (project.progress / 100) * screenWidth * 0.45,
                              decoration: BoxDecoration(
                                color: const Color(0xFFF3B312),
                                borderRadius: BorderRadius.circular(5),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          const Icon(Icons.flag, color: Colors.white, size: 12),
                          Text(
                            "  ${DateFormat('EEE, M/d/y').format(project.dueDate)}",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: screenWidth * 0.025,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
