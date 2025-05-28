import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class Member extends StatelessWidget {
  final String groupCode;

  const Member({super.key, required this.groupCode});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StreamBuilder<QuerySnapshot>(
        stream:
            FirebaseFirestore.instance
                .collection('group')
                .doc(groupCode)
                .collection('users')
                .orderBy('points', descending: true)
                .snapshots(),

        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(
              child: Text(
                'No members found',
                style: TextStyle(color: Colors.white70),
              ),
            );
          }

          final members = snapshot.data!.docs;
          return ListView.builder(
            itemCount: members.length,
            itemBuilder: (context, index) {
              final member = members[index].data() as Map<String, dynamic>;
              return Padding(
                padding: const EdgeInsets.all(4.0),
                child: ListTile(
                  tileColor: Color.fromARGB(201, 54, 69, 109),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  leading: Icon(Icons.person, color: Colors.white),
                  title: Text(
                    member['name'] ?? 'Unnamed',
                    style: TextStyle(color: Colors.white),
                  ),
                  trailing: Text(
                    '${member['points'] ?? 100} pts',
                    style: TextStyle(color: Colors.white70),
                  ),
                ),
              );
            },
          );
        },
      ),
      //backgroundColor: Color.fromARGB(255, 30, 40, 65),
    );
  }
}
