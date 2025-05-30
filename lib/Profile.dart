import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AppUser {
  final String id;
  final String name;
  final String email;
  final String? photoURL;
  
  AppUser({
    required this.id,
    required this.name,
    required this.email,
    this.photoURL,
  });

  factory AppUser.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    if (data == null) {
      throw Exception("User document data is null for document ID: ${doc.id}");
    }
    return AppUser(
      id: doc.id,
      name: data['name'] ?? 'No Name Provided',
      email: data['email'] ?? 'No Email Provided',
      photoURL: data['photoURL'] as String?,
    );
  }   Map<String, dynamic> toMap() {
    return {
      'name': name,
      'email': email,
      'photoURL': photoURL,
    };
  }
}
class UserRepository {
  final FirebaseFirestore _firestore;

  UserRepository(this._firestore);

  Future<void> createUser(AppUser user) async {
    await _firestore.collection('users').doc(user.id).set(user.toMap());
  }

  Stream<int> getUserProjectsCountStream(String userId) {
    if (userId.isEmpty) {
      return Stream.value(0);
    }
    return _firestore
        .collection('users') // يفترض أن تكون هذه هي المجموعة الصحيحة للمشاريع الخاصة بالمستخدم
        .doc(userId)
        .collection('projects') // المجموعة الفرعية للمشاريع تحت المستخدم
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }

  Stream<AppUser> getUser(String userId) {
    return _firestore.collection('users').doc(userId).snapshots().map((doc) {
      if (!doc.exists || doc.data() == null) {
        throw Exception('User document not found or data is null for UID: $userId');
      }
      return AppUser.fromFirestore(doc as DocumentSnapshot<Map<String, dynamic>>);
    });
  }

  Stream<int> getDoneTasksCountStream(String userId) {
    if (userId.isEmpty) {
      return Stream.value(0);
    }
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('tasks')
        .where('done', isEqualTo: true) 
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }

   Future<void> updateUserProfile(String uid, String newName, String? newPhotoURL) async {
    User? firebaseUser = FirebaseAuth.instance.currentUser;
    if (firebaseUser != null && firebaseUser.uid == uid) {
      await firebaseUser.updateDisplayName(newName);
      if (newPhotoURL != null) {
        await firebaseUser.updatePhotoURL(newPhotoURL);
      }
      Map<String, dynamic> updates = {'name': newName};
      if (newPhotoURL != null) {
        updates['photoURL'] = newPhotoURL;
      }
      await _firestore.collection('users').doc(uid).update(updates);
      print("User profile updated in Auth and Firestore.");
    }
  }
}

class UserProfileScreen extends StatefulWidget {
  const UserProfileScreen({super.key});

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  late final UserRepository _userRepository;
  User? _currentUser;
  Stream<AppUser>? _userProfileStream;
  Stream<int>? _userProjectsCountStream;
  Stream<int>? _userDoneTasksCountStream;

  @override
  void initState() {
    super.initState();
    final firestore = FirebaseFirestore.instance;
    _userRepository = UserRepository(firestore);

    _currentUser = FirebaseAuth.instance.currentUser;
    _updateStreams();

    FirebaseAuth.instance.userChanges().listen((user) {
      if (mounted) {
        setState(() {
          _currentUser = user;
          _updateStreams();
        });
      }
    });
  }

  void _updateStreams() {
    if (_currentUser != null) {
      _userProfileStream = _userRepository.getUser(_currentUser!.uid);
      _userProjectsCountStream = _userRepository.getUserProjectsCountStream(_currentUser!.uid);
      _userDoneTasksCountStream = _userRepository.getDoneTasksCountStream(_currentUser!.uid);
    } else {
      _userProfileStream = null;
      _userProjectsCountStream = Stream.value(0);
      _userDoneTasksCountStream = Stream.value(0);
    }
  }

  Future<void> _logout() async {
    try {
      await FirebaseAuth.instance.signOut();
      if (mounted) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to logout: ${e.toString()}')),
        );
      }
    }
  }

  void _navigateToEditProfile(AppUser currentUserProfile) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Edit Profile page (not implemented yet).')),
    );
  }

  @override
  Widget build(BuildContext context) {
        var username = FirebaseAuth.instance.currentUser?.displayName;

    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 13, 18, 45),
      appBar: AppBar(
        title: const Text('My Profile', style: TextStyle(color: Colors.white)),
        backgroundColor: const Color.fromARGB(255, 23, 30, 70),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: StreamBuilder<AppUser>(
        stream: _userProfileStream,
        builder: (context, appUserSnapshot) {
          if (appUserSnapshot.connectionState == ConnectionState.waiting &&
              !appUserSnapshot.hasData) {
            return const Center(
                child: CircularProgressIndicator(color: Colors.amber));
          }

          final AppUser appUser = appUserSnapshot.data!;

          return StreamBuilder<int>(
            stream: _userProjectsCountStream,
            initialData: 0,
            builder: (context, projectsCountSnapshot) {
              final int projectsCount = projectsCountSnapshot.data ?? 0;
              return StreamBuilder<int>(
                stream: _userDoneTasksCountStream,
                initialData: 0,
                builder: (context, doneTasksCountSnapshot) {
                  final int doneTasksCount = doneTasksCountSnapshot.data ?? 0;
                  if (doneTasksCountSnapshot.hasError) { // معالجة الخطأ لعدد المهام
                    print("Error loading done tasks count: ${doneTasksCountSnapshot.error}");
                  }

                  return ListView(
                    padding: const EdgeInsets.all(20.0),
                    children: [
                      Center(
                        child: Column(
                          children: [
                            CircleAvatar(
                              radius: 55,
                              backgroundColor: Colors.amber,
                              child: CircleAvatar(
                                radius: 50,
                                backgroundImage: appUser.photoURL != null &&
                                        appUser.photoURL!.isNotEmpty
                                    ? NetworkImage(appUser.photoURL!)
                                    : null,
                                child: (appUser.photoURL == null ||
                                        appUser.photoURL!.isEmpty)
                                    ? Icon(Icons.person,
                                        size: 60, color: Colors.grey[700])
                                    : null,
                              ),
                            ),
                            const SizedBox(height: 15),
                            Text(
                              "${username}",
                              style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              appUser.email,
                              style: TextStyle(
                                  fontSize: 16, color: Colors.grey[400]),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 30),
                      _buildStatsCard(projectsCount, doneTasksCount),
                      const SizedBox(height: 30),
                      ElevatedButton.icon(
                        icon: const Icon(Icons.edit_outlined,
                            color: Colors.black87),
                        label: const Text('Edit Profile',
                            style: TextStyle(
                                color: Colors.black87, fontSize: 16)),
                        onPressed: () => _navigateToEditProfile(appUser),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.amber,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                      const SizedBox(height: 15),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.logout, color: Colors.redAccent),
                        label: const Text('Logout',
                            style: TextStyle(
                                color: Colors.redAccent, fontSize: 16)),
                        onPressed: _logout,
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Colors.redAccent),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildStatsCard(int projectsCount, int doneTasksCount) {
    return Card(
      elevation: 4,
      color: const Color.fromARGB(255, 23, 30, 70),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildStatItem(Icons.folder_copy_outlined, "Projects",
                projectsCount.toString()),
            _buildStatItem(Icons.task_alt_outlined, "Done Tasks",
                doneTasksCount.toString()),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(IconData icon, String label, String value) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 30, color: Colors.amber),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
              fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(fontSize: 14, color: Colors.grey[400]),
        ),
      ],
    );
  }
}