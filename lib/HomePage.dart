import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_application_3/Profile.dart';
import 'package:flutter_application_3/addtask.dart';
import 'package:flutter_application_3/login.dart';
import 'package:flutter_application_3/projectsection.dart';
import 'package:get/route_manager.dart';

class HomePage extends StatefulWidget {
  @override
  _HomePageState createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;
    var username = FirebaseAuth.instance.currentUser?.displayName;

    return Scaffold(
      backgroundColor: const Color.fromRGBO(21, 27, 59, 1),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.only(left: 10, top: 5),
          child: IconButton(
            icon: Icon(Icons.account_circle, color: Colors.white),
            onPressed: (){
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => UserProfileScreen(
                   // name: username ?? "User",
                    //emailAddress: FirebaseAuth.instance.currentUser?.email ?? "No Email",
                  ),
                ),
              );
            },
            iconSize: screenWidth * 0.1,
          ),
        ),
        actions: [
          IconButton(
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              setState(() {
                Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (context) => Login()));
              });
            },
            icon: Icon(Icons.exit_to_app),
          ),
        ],
        title: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Text(
            "Hi $username",
            style: TextStyle(
              color: Colors.white,
              fontSize: screenWidth * 0.045,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "  Projects",
              style: TextStyle(
                color: Colors.white,
                fontSize: screenWidth * 0.05,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(height: screenHeight * 0.25, child: Projectsection()),
            SizedBox(height: screenHeight * 0.02),
            Expanded(child: AddTaskPage()),
          ],
        ),
      ),
    );
  }
}
