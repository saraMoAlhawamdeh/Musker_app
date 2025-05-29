import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_application_3/GroupDetails.dart';
import 'package:flutter_application_3/models/GroupModel.dart';
import 'package:flutter_application_3/GroupRepository.dart'; // أو services/group_repository.dart
import 'package:share_plus/share_plus.dart';


// 2. تغيير اسم الكلاس الرئيسي للويدجت
class GroupPage extends StatefulWidget { // كان اسمه Group سابقاً
  const GroupPage({super.key}); // تعديل بسيط للمُنشئ

  @override
  State<GroupPage> createState() => _GroupPageState();
}

class _GroupPageState extends State<GroupPage> {
  // 3. استخدام GroupRepository
  late final GroupRepository _groupRepository;
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _createNameController = TextEditingController();
  final TextEditingController _createDescriptionController = TextEditingController();

  // 4. تغيير طريقة تخزين وعرض المجموعات إلى Stream
  Stream<List<Group>>? _userGroupsStream;

  // لم نعد بحاجة لـ uid و firestore هنا بشكل مباشر، لأن Repository سيتعامل معها
  // final uid = FirebaseAuth.instance.currentUser!.uid; // يمكن إزالته
  // final firestore = FirebaseFirestore.instance; // يمكن إزالته

  @override
  void initState() {
    super.initState();
    // تهيئة المستودع
    _groupRepository = GroupRepository(FirebaseFirestore.instance);
    _loadUserGroups();
  }

  void _loadUserGroups() {
    // استخدام الدالة من المستودع
    setState(() {
      _userGroupsStream = _groupRepository.getUserGroups();
    });
  }

  // 5. تحديث دالة البحث والانضمام
  Future<void> _handleSearchAndJoinGroup() async {
    String code = _searchController.text.trim();
    if (code.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please enter a group code.")),
      );
      return;
    }

    _showLoadingDialog("Searching for group...");

    final Group? foundGroup = await _groupRepository.findGroupToJoinByCode(code);
    Navigator.pop(context); // إخفاء مؤشر التحميل

    if (foundGroup != null) {
      // التحقق مما إذا كان المستخدم عضواً بالفعل (اختياري، joinGroup تقوم بذلك أيضاً)
      final User? currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser != null) {
        final memberDoc = await FirebaseFirestore.instance
            .collection('groups')
            .doc(foundGroup.id)
            .collection('members')
            .doc(currentUser.uid)
            .get();
        if (memberDoc.exists) {
           ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("You are already a member of '${foundGroup.name}'.")),
          );
          _searchController.clear();
          return;
        }
      }

      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          backgroundColor: const Color.fromARGB(255, 54, 69, 109),
          title: const Text("Group Found", style: TextStyle(color: Colors.white)),
          content: Text(
            "Do you want to join '${foundGroup.name}'?", // استخدام foundGroup.name
            style: const TextStyle(color: Colors.white),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel", style: TextStyle(color: Colors.white)),
            ),
            TextButton(
              onPressed: () async {
                Navigator.pop(context); // إغلاق مربع حوار التأكيد
                _showLoadingDialog("Joining group...");

                // الانضمام باستخدام ID المجموعة التي تم العثور عليها
                bool success = await _groupRepository.joinGroup(foundGroup.id);
                Navigator.pop(context); // إخفاء مؤشر التحميل

                if (success) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text("Successfully joined '${foundGroup.name}'!")),
                  );
                  _searchController.clear();
                  // لا حاجة لاستدعاء _loadUserGroups() يدوياً لأن StreamBuilder سيتحدث
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Failed to join group. You might already be a member or an error occurred.")),
                  );
                }
              },
              child: const Text("Join", style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Group not found with that code.")),
      );
    }
  }

  // 6. تحديث دالة إنشاء المجموعة
  Future<void> _handleCreateGroup() async {
    String name = _createNameController.text.trim();
    String description = _createDescriptionController.text.trim();

    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Group name cannot be empty.")),
      );
      return;
    }
    Navigator.pop(context); // إغلاق مربع حوار الإنشاء
    _showLoadingDialog("Creating group...");

    final newGroupId = await _groupRepository.createGroup(name, description);
    Navigator.pop(context); // إخفاء مؤشر التحميل

    if (newGroupId != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Group '$name' created successfully!")),
      );
      _createNameController.clear();
      _createDescriptionController.clear();
      // لا حاجة لاستدعاء _loadUserGroups() يدوياً
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Failed to create group.")),
      );
    }
  }
  
  void _showLoadingDialog(String message) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: const Color.fromARGB(255, 54, 69, 109),
        content: Row(
          children: [
            const CircularProgressIndicator(valueColor: AlwaysStoppedAnimation<Color>(Colors.white)),
            const SizedBox(width: 20),
            Text(message, style: const TextStyle(color: Colors.white)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "My Groups",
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
                      controller: _searchController,
                      decoration: const InputDecoration(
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
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.search, color: Colors.white),
                    onPressed: _handleSearchAndJoinGroup, // تم التحديث
                  ),
                  IconButton(
                    icon: const Icon(Icons.add, color: Colors.white),
                    onPressed: () {
                      _createNameController.clear();
                      _createDescriptionController.clear();
                      showDialog(
                        context: context,
                        builder: (_) => AlertDialog(
                          backgroundColor: const Color.fromARGB(255, 54, 69, 109),
                          title: const Text(
                            "Create Group",
                            style: TextStyle(color: Colors.white),
                          ),
                          content: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              TextField(
                                controller: _createNameController,
                                style: const TextStyle(color: Colors.white),
                                decoration: const InputDecoration(
                                  hintText: "Group name",
                                  hintStyle: TextStyle(color: Colors.white70),
                                  // ... (باقي خصائص Decoration)
                                ),
                              ),
                              const SizedBox(height: 10),
                              TextField(
                                controller: _createDescriptionController,
                                style: const TextStyle(color: Colors.white),
                                decoration: const InputDecoration(
                                  hintText: "Description",
                                   hintStyle: TextStyle(color: Colors.white70),
                                  // ... (باقي خصائص Decoration)
                                ),
                              ),
                            ],
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: const Text("Cancel", style: TextStyle(color: Colors.white)),
                            ),
                            TextButton(
                              onPressed: _handleCreateGroup, // تم التحديث
                              child: const Text("Create", style: TextStyle(color: Colors.white)),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              // 7. استخدام StreamBuilder لعرض قائمة المجموعات
              child: StreamBuilder<List<Group>>(
                stream: _userGroupsStream,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    print("Error loading groups: ${snapshot.error}");
                    return const Center(
                        child: Text("Error loading groups.", style: TextStyle(color: Colors.white54)));
                  }
                  final userJoinedGroups = snapshot.data; // الاسم الجديد للمتغير
                  if (userJoinedGroups == null || userJoinedGroups.isEmpty) {
                    return const Center(
                      child: Text(
                        "No groups yet. Create or join one!",
                        style: TextStyle(color: Colors.white54),
                        textAlign: TextAlign.center,
                      ),
                    );
                  }

                  return ListView.builder(
                    itemCount: userJoinedGroups.length,
                    itemBuilder: (context, index) {
                      final group = userJoinedGroups[index]; // الآن هذا من النوع Group الموحد
                      return Card(
                        color: const Color.fromARGB(255, 18, 132, 138),
                        child: ListTile(
                          title: Text(
                            group.name, // استخدام group.name
                            style: const TextStyle(color: Colors.white),
                          ),
                          subtitle: group.groupCode != null ? GestureDetector( // التحقق من أن groupCode ليس null
                            onTap: () {
                              Clipboard.setData(
                                ClipboardData(text: group.groupCode!), // استخدام علامة ! للتأكيد أنه ليس null هنا
                              );
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text("Group code copied!"),
                                ),
                              );
                            },
                            child: Text(
                              "Code: ${group.groupCode}",
                              style: const TextStyle(
                                color: Color.fromARGB(209, 230, 230, 230),
                              ),
                            ),
                          ) : null, // لا تعرض شيئاً إذا كان groupCode فارغاً
                          leading: const Icon(Icons.group, color: Colors.white),
                          trailing: group.groupCode != null ? IconButton(
                            icon: const Icon(Icons.share, color: Colors.white),
                            onPressed: () async {
                              final shareText =
                                  "Join my group '${group.name}' on MyApp! Use code: ${group.groupCode}";
                              await Share.share(shareText);
                            },
                          ) : null,
                          onTap: () async {
                            // 8. تمرير كائن Group الموحد إلى GroupDetailsPage
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => GroupDetailsPage(group: group), // تمرير الكائن الصحيح
                              ),
                            );
                            // لا حاجة لـ shouldRefresh هنا لأن StreamBuilder سيتعامل مع التحديثات
                          },
                        ),
                      );
                    },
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