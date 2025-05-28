import 'package:flutter/material.dart';
import 'package:flutter_application_3/rebort.dart';
import 'package:flutter_application_3/setting.dart';
import 'package:get/get.dart';

class Profile extends StatefulWidget {
  String userName = "name";
  String email = "emailAddress";
  int projectsInProgress = 3;
  int finishedProjects = 5;
  int tasks = 12;
  Profile({super.key, required String emailAddress, required String name});

  @override
  State<Profile> createState() => _ProfileState();
}

class _ProfileState extends State<Profile> {
  // Dummy user data
  

  void _changePassword() {
    // Show dialog to change password (dummy)
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text("Change Password"),
        content: Text("Password change functionality goes here."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text("OK"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2, // عدد التبويبات
      child: Scaffold(
        appBar: AppBar(
          title: Text("Profile", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          actions: [
            PopupMenuButton(
              itemBuilder: (context) => [
                PopupMenuItem(
                  child: Text('data'),
                  onTap: () => print("fffff"),
                ),
              ],
            )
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
          ),
          bottom: const TabBar(
            unselectedLabelColor: Colors.amber,
            labelColor: Colors.white,
            tabs: [
              Tab(text: "Report"),
              Tab(text: "Setting"),
            ],
          ),
        ),
    /*    body: TabBarView(
          children: [
            // First tab: Profile info
            SingleChildScrollView(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ListTile(
                    leading: CircleAvatar(
                      child: Icon(Icons.person),
                    ),
                    title: Text(userName, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
                    subtitle: Text(email),
                  ),
                  SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: _changePassword,
                    icon: Icon(Icons.lock),
                    label: Text("Change Password"),
                  ),
                  SizedBox(height: 24),
                  Card(
                    child: ListTile(
                      leading: Icon(Icons.work_outline),
                      title: Text("Projects In Progress"),
                      trailing: Text("$projectsInProgress"),
                    ),
                  ),
                  Card(
                    child: ListTile(
                      leading: Icon(Icons.check_circle_outline),
                      title: Text("Finished Projects"),
                      trailing: Text("$finishedProjects"),
                    ),
                  ),
                  Card(
                    child: ListTile(
                      leading: Icon(Icons.task),
                      title: Text("Tasks"),
                      trailing: Text("$tasks"),
                    ),
                  ),
                ],
              ),
            ),
            // Second tab: Setting (existing)
            Setting(),
          ],
        ),*/
      ),
    );
  }
}