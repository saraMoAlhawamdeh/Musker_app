import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_application_3/GroupDetails.dart';
import 'package:share_plus/share_plus.dart';

class GroupModel {
  final String name;
  final String code;
  final String description;

  GroupModel({
    required this.name,
    required this.code,
    required this.description,
  });

  Map<String, dynamic> toMap() {
    return {'name': name, 'code': code, 'description': description};
  }

  factory GroupModel.fromMap(Map<String, dynamic> map) {
    return GroupModel(
      name: map['name'],
      code: map['code'],
      description: map['description'] ?? '',
    );
  }
}

class Group extends StatefulWidget {
  const Group({super.key});

  @override
  State<Group> createState() => _GroupState();
}

class _GroupState extends State<Group> {
  List<GroupModel> groups = [];
  TextEditingController searchController = TextEditingController();
  TextEditingController createController = TextEditingController();
  TextEditingController desController = TextEditingController();

  final uid = FirebaseAuth.instance.currentUser!.uid;
  final firestore = FirebaseFirestore.instance;

  @override
  void initState() {
    super.initState();
    loadUserGroups();
  }

  Future<void> loadUserGroups() async {
    final snapshot =
        await firestore.collection('users').doc(uid).collection('group').get();
    final data =
        snapshot.docs.map((doc) => GroupModel.fromMap(doc.data())).toList();
    setState(() {
      groups = data;
    });
  }

  Future<void> searchGroup() async {
    String code = searchController.text.trim();
    final snapshot = await firestore.collection('group').doc(code).get();

    if (snapshot.exists) {
      final group = GroupModel.fromMap(snapshot.data()!);
      showDialog(
        context: context,
        builder:
            (_) => AlertDialog(
              backgroundColor: Color.fromARGB(255, 54, 69, 109),
              title: Text("Group found", style: TextStyle(color: Colors.white)),
              content: Text(
                "Do you want to join '${group.name}'?",
                style: TextStyle(color: Colors.white),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text("Cancel", style: TextStyle(color: Colors.white)),
                ),
                TextButton(
                  onPressed: () async {
                    Navigator.pop(context);

                    final user = FirebaseAuth.instance.currentUser;
                    await firestore
                        .collection('users')
                        .doc(uid)
                        .collection('group')
                        .doc(code)
                        .set(group.toMap());

                    await firestore
                        .collection('group')
                        .doc(code)
                        .collection('users')
                        .doc(uid)
                        .set({
                          'name': user!.displayName ?? '',
                          'email': user.email ?? '',
                          'uid': uid,
                          'points': 0, // لازم يكون موجود
                        });

                    loadUserGroups();

                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text("Joined '${group.name}'")),
                    );
                  },
                  child: Text("Join", style: TextStyle(color: Colors.white)),
                ),
              ],
            ),
      );
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Group not found")));
    }
  }

  Future<void> createGroup(String name, String description) async {
    final code = DateTime.now().millisecondsSinceEpoch.toString().substring(7);
    final newGroup = GroupModel(
      name: name,
      code: code,
      description: description,
    );

    final user = FirebaseAuth.instance.currentUser;
    await firestore.collection('group').doc(code).set(newGroup.toMap());

    await firestore
        .collection('users')
        .doc(uid)
        .collection('group')
        .doc(code)
        .set(newGroup.toMap());

    await firestore
        .collection('group')
        .doc(code)
        .collection('users')
        .doc(uid)
        .set({
          'name': user!.displayName ?? '',
          'email': user.email ?? '',
          'uid': uid,
          'points': 0,
        });

    Navigator.pop(context);
    createController.clear();
    desController.clear();
    loadUserGroups();

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text("Group '$name' created!")));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          "My Group",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.transparent,
      ),
      body: Padding(
        padding: const EdgeInsets.only(left: 15, right: 15, top: 10),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(4.0),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: searchController,
                      decoration: InputDecoration(
                        hintText: "Enter group code",
                        hintStyle: TextStyle(color: Colors.white70),
                        enabledBorder: OutlineInputBorder(
                          borderSide: BorderSide(color: Colors.white),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderSide: BorderSide(color: Colors.white),
                        ),
                        contentPadding: EdgeInsets.symmetric(horizontal: 12),
                      ),
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.search, color: Colors.white),
                    onPressed: searchGroup,
                  ),
                  IconButton(
                    icon: Icon(Icons.add, color: Colors.white),
                    onPressed: () {
                      showDialog(
                        context: context,
                        builder:
                            (_) => AlertDialog(
                              backgroundColor: Color.fromARGB(255, 54, 69, 109),
                              title: Text(
                                "Create Group",
                                style: TextStyle(color: Colors.white),
                              ),
                              content: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  TextField(
                                    controller: createController,
                                    style: TextStyle(color: Colors.white),
                                    decoration: InputDecoration(
                                      hintText: "Group name",
                                      hintStyle: TextStyle(
                                        color: Colors.white70,
                                      ),
                                      enabledBorder: OutlineInputBorder(
                                        borderSide: BorderSide(
                                          color: Colors.white,
                                        ),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderSide: BorderSide(
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                  SizedBox(height: 10),
                                  TextField(
                                    controller: desController,
                                    style: TextStyle(color: Colors.white),
                                    decoration: InputDecoration(
                                      hintText: "Description",
                                      hintStyle: TextStyle(
                                        color: Colors.white70,
                                      ),
                                      enabledBorder: OutlineInputBorder(
                                        borderSide: BorderSide(
                                          color: Colors.white,
                                        ),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderSide: BorderSide(
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(context),
                                  child: Text(
                                    "Cancel",
                                    style: TextStyle(color: Colors.white),
                                  ),
                                ),
                                TextButton(
                                  onPressed: () {
                                    if (createController.text
                                        .trim()
                                        .isNotEmpty) {
                                      createGroup(
                                        createController.text.trim(),
                                        desController.text.trim(),
                                      );
                                    }
                                  },
                                  child: Text(
                                    "Create",
                                    style: TextStyle(color: Colors.white),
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
            SizedBox(height: 10),
            Expanded(
              child:
                  groups.isEmpty
                      ? Center(
                        child: Text(
                          "No groups yet",
                          style: TextStyle(color: Colors.white54),
                        ),
                      )
                      : ListView.builder(
                        itemCount: groups.length,
                        itemBuilder: (context, index) {
                          final group = groups[index];
                          return Card(
                            color: Color.fromARGB(255, 18, 132, 138),
                            child: ListTile(
                              title: Text(
                                group.name,
                                style: TextStyle(color: Colors.white),
                              ),
                              subtitle: GestureDetector(
                                onTap: () {
                                  Clipboard.setData(
                                    ClipboardData(text: group.code),
                                  );
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text("Group code copied!"),
                                    ),
                                  );
                                },
                                child: Text(
                                  "Code: ${group.code}",
                                  style: TextStyle(
                                    color: const Color.fromARGB(
                                      209,
                                      230,
                                      230,
                                      230,
                                    ),
                                  ),
                                ),
                              ),
                              leading: Icon(Icons.group, color: Colors.white),
                              trailing: IconButton(
                                icon: Icon(Icons.share, color: Colors.white),
                                onPressed: () async {
                                  // Import 'package:share_plus/share_plus.dart';
                                  final shareText =
                                      "Join my group '${group.name}' on MyApp! Use code: ${group.code}";
                                  // ignore: use_build_context_synchronously
                                  await Share.share(shareText);
                                },
                              ),
                              onTap: () async {
                                final shouldRefresh = await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder:
                                        (_) => GroupDetailsPage(group: group),
                                  ),
                                );
                                if (shouldRefresh == true) {
                                  setState(() {
                                    groups.removeWhere(
                                      (g) => g.code == group.code,
                                    );
                                  });
                                }
                              },
                            ),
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
