import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_application_3/ChatRepository.dart';
import 'package:flutter_application_3/GroupRepository.dart';
import 'package:flutter_application_3/GroupTimerProvider.dart';
import 'package:flutter_application_3/HomePage.dart';
import 'package:flutter_application_3/Providers/timer_provider.dart';
import 'package:flutter_application_3/SessionRepository.dart';
import 'package:flutter_application_3/UserRepository.dart';
import 'package:flutter_application_3/addtask.dart';
import 'package:flutter_application_3/login.dart';
import 'package:flutter_application_3/mainNav.dart';
import 'package:flutter_application_3/models/task.dart';
import 'package:flutter_application_3/signup.dart';
import 'package:flutter_application_3/time_Cus.dart';
import 'package:get/get_navigation/src/root/get_material_app.dart';
import 'package:get/get_navigation/src/routes/get_route.dart';
import 'package:provider/provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  final firestore = FirebaseFirestore.instance;

  FirebaseFirestore.instance.settings = Settings(
    persistenceEnabled: true,
    cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
  );
  print("Firebase initialized successfully");

  runApp(
    MultiProvider(
      providers: [
        Provider(create: (_) => firestore),
        Provider(create: (_) => UserRepository(firestore)),
        Provider(create: (_) => GroupRepository(firestore)),
        Provider(create: (_) => SessionRepository(firestore)),
        Provider(create: (_) => ChatRepository(firestore)),
        ChangeNotifierProvider(
          create:
              (context) => GroupTimerProvider(
                groupRepository: context.read<GroupRepository>(),
                sessionRepository: context.read<SessionRepository>(),
              ),
        ),
        ChangeNotifierProvider(create: (context) => TimerProvider()),
      ],
      child: MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.indigo,
        fontFamily: "Quicksand",
        scaffoldBackgroundColor: const Color.fromRGBO(21, 27, 59, 1),
      ),
      // home: authChecke(), // سنستخدم initialRoute بدلاً من home
      initialRoute: '/',
      getPages: [
        GetPage(name: '/', page: () => authChecke()),
        GetPage(name: '/login', page: () => Login()),
        GetPage(name: '/signup', page: () => Signup()),
        GetPage(name: '/home', page: () => HomePage()),
        GetPage(name: '/mainNav', page: () => Nav()),
        GetPage(name: '/addtask', page: () => AddTaskPage()),
        GetPage(
          name: '/timeline',
          page:
              () => TimeLine(
                Task(
                  id: '',
                  title: '',
                  note: '',
                  done: false,
                  sTime: null,
                  eTime: null,
                ),
              ),
        ),
      ],
    );
  }
}

class authChecke extends StatefulWidget {
  const authChecke({super.key});

  @override
  State<authChecke> createState() => _authCheckeState();
}

class _authCheckeState extends State<authChecke> {
  @override
  void initState() {
    super.initState();

    checkAuthState();
  }

  bool isLoading = true;
  bool isLoggedIn = false;
  Future<void> checkAuthState() async {
    await Future.delayed(const Duration(seconds: 1));
    final user = FirebaseAuth.instance.currentUser;
    setState(() {
      isLoggedIn = user != null;
      isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    } else {
      return isLoggedIn ? Nav() : Login();
    }
  }
}
