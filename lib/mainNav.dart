import 'package:flutter/material.dart';
import 'package:flutter_application_3/HomePage.dart';

import 'package:flutter_application_3/Timer.dart';
import 'package:flutter_application_3/group_page.dart';

class Nav extends StatefulWidget {
  const Nav({super.key});

  @override
  State<Nav> createState() => _MyWidgetState();
}

class _MyWidgetState extends State<Nav> {
  int navIndex = 0;

  final List<Widget> pages = [
     HomePage(),
     Timer(),
     GroupPage()
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: pages[navIndex], 
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: navIndex,
        onTap: (value) {
          setState(() {
            navIndex = value;
          });
        },
        backgroundColor: const Color.fromARGB(255, 19, 22, 39),
        fixedColor: Colors.white,
        unselectedItemColor: const Color.fromARGB(129, 255, 255, 255),
        elevation: 5,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.timer), label: 'Timer'),
          BottomNavigationBarItem(icon: Icon(Icons.group), label: "Group"),
        ],
      ),
    );
  }
}

