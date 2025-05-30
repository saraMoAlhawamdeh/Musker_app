import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_application_3/models/GroupModel.dart';
import 'package:flutter_application_3/models/SessionGroup.dart';

class GroupRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  GroupRepository(this._firestore);

  String _generateGroupCode() {
    return DateTime.now().millisecondsSinceEpoch.toString().substring(7);
  }

  Future<String?> createGroup(String name, String description) async {
    final User? currentUser = _auth.currentUser;
    if (currentUser == null) {
      print("User not logged in to create group");
      return null;
    }

    final String newGroupId = _firestore.collection('groups').doc().id;
    final String groupCode = _generateGroupCode();

    final newGroup = Group(
      id: newGroupId, // استخدام الـ ID الذي تم إنشاؤه
      name: name,
      description: description,
      createdBy: currentUser.uid,
      createdAt: Timestamp.now(),
      groupCode: groupCode,
    );

    final creatorAsMember = GroupMember(
      userId: currentUser.uid, // سيكون هو معرّف المستند للعضو
      name: currentUser.displayName ?? 'Creator',
      photoUrl: currentUser.photoURL,
      isAdmin: true,
      joinDate: Timestamp.now(),
      points: 0,
    );

    final userGroupReference = UserGroupReference(
      groupId: newGroupId, // معرّف المجموعة التي تم إنشاؤها
      groupName: name, // اسم المجموعة لسهولة العرض
      joinedAt: Timestamp.now(),
    );

    final batch = _firestore.batch();
    final groupDocRef = _firestore.collection('groups').doc(newGroupId);
    batch.set(groupDocRef, newGroup.toMap());

    final memberDocRef = groupDocRef.collection('members').doc(currentUser.uid);
    batch.set(memberDocRef, creatorAsMember.toMap());

    final userGroupsEntryRef = _firestore
        .collection('users')
        .doc(currentUser.uid)
        .collection('groups')
        .doc(newGroupId);
    batch.set(userGroupsEntryRef, userGroupReference.toMap());

    try {
      await batch.commit();
      return newGroupId; // إرجاع ID المجموعة الجديدة
    } catch (e) {
      print("Error creating group: $e");
      return null;
    }
  }

  Future<void> addMemberPoints({
    required String groupId,
    required String userId,
    required int points,
  }) async {
    final memberDocRef = _firestore
        .collection('groups')
        .doc(groupId)
        .collection('members')
        .doc(userId);

    try {
      // استخدام FieldValue.increment لزيادة النقاط بشكل آمن
      await memberDocRef.update({'points': FieldValue.increment(points)});
      print("Added $points points to member $userId in group $groupId");
    } catch (e) {
      print("Error adding points to member $userId: $e");
      throw Exception("Failed to add points: $e");
    }
  }

  Stream<List<Group>> getUserGroups() {
    final User? currentUser = _auth.currentUser;
    if (currentUser == null) {
      return Stream.value([]);
    }

    return _firestore
        .collection('users')
        .doc(currentUser.uid)
        .collection(
          'groups',
        ) // اسم المجموعة الفرعية التي تحتوي على مراجع المجموعات
        .orderBy('joinedAt', descending: true)
        .snapshots()
        .asyncMap((userGroupsSnapshot) async {
          List<Group> actualGroups = [];
          for (var refDoc in userGroupsSnapshot.docs) {
            UserGroupReference groupRefModel = UserGroupReference.fromFirestore(
              refDoc,
            );
            // String groupIdToFetch = groupRefModel.groupId;
            // بما أن معرّف مستند المرجع هو نفسه groupId
            String groupIdToFetch = refDoc.id;

            DocumentSnapshot groupDoc =
                await _firestore.collection('groups').doc(groupIdToFetch).get();
            if (groupDoc.exists) {
              actualGroups.add(Group.fromFirestore(groupDoc));
            }
          }
          return actualGroups;
        });
  }

  // --- جلب تفاصيل مجموعة معينة ---
  Stream<Group?> getGroupDetails(String groupId) {
    return _firestore.collection('groups').doc(groupId).snapshots().map((doc) {
      if (doc.exists) {
        return Group.fromFirestore(doc);
      }
      return null;
    });
  }

  // --- جلب أعضاء مجموعة معينة ---
  Stream<List<GroupMember>> getGroupMembers(String groupId) {
    return _firestore
        .collection('groups')
        .doc(groupId)
        .collection('members')
        .orderBy('joinDate')
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs
                  .map((doc) => GroupMember.fromFirestore(doc))
                  .toList(),
        );
  }

  // --- البحث عن مجموعة بواسطة groupCode (للعثور على ID المجموعة) ---
 // داخل GroupRepository.dart
Future<Group?> findGroupToJoinByCode(String groupCode) async {
  if (groupCode.trim().isEmpty) {
    print("GroupRepo: findGroupToJoinByCode - groupCode is empty. Returning null.");
    return null;
  }

  print("GroupRepo: findGroupToJoinByCode - Searching for group with code: '${groupCode.trim()}'");
  final querySnapshot = await _firestore
      .collection('groups')
      .where('groupCode', isEqualTo: groupCode.trim()) // تأكدي أن اسم الحقل 'groupCode' صحيح
      .limit(1)
      .get();

  print("GroupRepo: findGroupToJoinByCode - Found ${querySnapshot.docs.length} docs matching code '${groupCode.trim()}'.");

  if (querySnapshot.docs.isNotEmpty) {
    final docSnapshot = querySnapshot.docs.first as DocumentSnapshot<Map<String, dynamic>>; // تحديد النوع
    print("GroupRepo: findGroupToJoinByCode - Document ID found: ${docSnapshot.id}");
    print("GroupRepo: findGroupToJoinByCode - Document data: ${docSnapshot.data()}");
    try {
      final Group foundGroup = Group.fromFirestore(docSnapshot);
      print("GroupRepo: findGroupToJoinByCode - Parsed Group: id=${foundGroup.id}, name=${foundGroup.name}, code=${foundGroup.groupCode}");
      return foundGroup; // --- !!! إرجاع المجموعة التي تم العثور عليها وتحويلها !!! ---
    } catch (e, s) {
      print("GroupRepo: findGroupToJoinByCode - ERROR parsing Group from Firestore data: $e\n$s");
      return null;
    }
  } else {
    print("GroupRepo: findGroupToJoinByCode - No group found with code '${groupCode.trim()}'. Returning null.");
    return null;
  }
}
  // --- الانضمام إلى مجموعة (بعد العثور عليها بواسطة ID) ---
  Future<bool> joinGroup(String groupIdToJoin) async {
    final User? currentUser = _auth.currentUser;
    if (currentUser == null) {
      print("User not logged in to join group");
      return false;
    }

    // 1. التحقق مما إذا كانت المجموعة موجودة (اختياري، findGroupToJoinByCode يقوم بذلك)
    final groupDoc =
        await _firestore.collection('groups').doc(groupIdToJoin).get();
    if (!groupDoc.exists) {
      print("Group with ID $groupIdToJoin not found.");
      return false;
    }
    final groupData = Group.fromFirestore(groupDoc);

    // 2. التحقق مما إذا كان المستخدم عضواً بالفعل
    final memberDoc =
        await _firestore
            .collection('groups')
            .doc(groupIdToJoin)
            .collection('members')
            .doc(currentUser.uid)
            .get();

    if (memberDoc.exists) {
      print("User is already a member of this group.");
      // يمكن إرجاع true هنا إذا كان القصد هو "المستخدم الآن في المجموعة"
      return true;
    }

    // 3. إضافة المستخدم كعضو جديد
    final newMember = GroupMember(
      userId: currentUser.uid,
      name: currentUser.displayName ?? 'New Member',
      photoUrl: currentUser.photoURL,
      isAdmin: false,
      joinDate: Timestamp.now(),
      points: 0,
    );

    // 4. إضافة مرجع المجموعة إلى قائمة مجموعات المستخدم
    final userGroupReference = UserGroupReference(
      groupId: groupIdToJoin,
      groupName: groupData.name, // اسم المجموعة من البيانات التي تم جلبها
      joinedAt: Timestamp.now(),
    );

    final batch = _firestore.batch();

    final memberDocRef = _firestore
        .collection('groups')
        .doc(groupIdToJoin)
        .collection('members')
        .doc(currentUser.uid);
    batch.set(memberDocRef, newMember.toMap());

    final userGroupsEntryRef = _firestore
        .collection('users')
        .doc(currentUser.uid)
        .collection('groups') // اسم المجموعة الفرعية
        .doc(groupIdToJoin); // استخدام groupId كمعرف للمستند
    batch.set(userGroupsEntryRef, userGroupReference.toMap());

    try {
      await batch.commit();
      return true;
    } catch (e) {
      print("Error joining group: $e");
      return false;
    }
  }

  // --- مغادرة المجموعة ---
  Future<bool> leaveGroup(String groupId) async {
    final User? currentUser = _auth.currentUser;
    if (currentUser == null) {
      print("User not logged in to leave group");
      return false;
    }

    final batch = _firestore.batch();

    // 1. إزالة العضو من المجموعة الفرعية 'members' في المجموعة الرئيسية
    final memberDocRef = _firestore
        .collection('groups')
        .doc(groupId)
        .collection('members')
        .doc(currentUser.uid);
    batch.delete(memberDocRef);

    // 2. إزالة مرجع المجموعة من قائمة مجموعات المستخدم
    final userGroupsEntryRef = _firestore
        .collection('users')
        .doc(currentUser.uid)
        .collection('groups') // اسم المجموعة الفرعية
        .doc(groupId);
    batch.delete(userGroupsEntryRef);

    try {
      await batch.commit();
      return true;
    } catch (e) {
      print("Error leaving group: $e");
      return false;
    }
  }
}
