import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:intl/intl.dart'; // Required for Firebase.initializeApp

class Message extends StatefulWidget {
  final String groupCode;
  const Message({super.key, required this.groupCode});

  @override
  State<Message> createState() => _MessageState();
}

class _MessageState extends State<Message> {
  final TextEditingController _messageController = TextEditingController();
  final User? _currentUser =
      FirebaseAuth.instance.currentUser; // Get current authenticated user

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  /// Sends a message to the Firestore 'group_messages' collection.
  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _currentUser == null)
      return; // Don't send empty messages or if no user

    // Get the sender's name. Prioritize displayName, then part of email, then "Anonymous".
    final senderName =
        _currentUser?.displayName ??
        _currentUser?.email?.split('@')[0] ??
        'Anonymous User';

    await FirebaseFirestore.instance
        .collection('group')
        .doc(widget.groupCode)
        .collection('group_messages')
        .add({
          'text': text,
          'senderName': senderName,
          'senderId': _currentUser!.uid,
          'timestamp': FieldValue.serverTimestamp(),
        });

    _messageController.clear(); // Clear input field after sending
  }

  @override
  Widget build(BuildContext context) {
    // If no user is logged in, display a message (or navigate to login)
    if (_currentUser == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Group Chat (Not Logged In)')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(16.0),
            child: Text(
              'You must be logged in to participate in the chat. Please log in through your authentication screen.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: Colors.white),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      body: Column(
        children: [
          Expanded(
            // StreamBuilder to listen for real-time messages from Firestore
            child: StreamBuilder(
              stream:
                  FirebaseFirestore.instance
                      .collection('group')
                      .doc(widget.groupCode)
                      .collection('group_messages')
                      .orderBy('timestamp', descending: true)
                      .snapshots(),

              builder: (context, AsyncSnapshot<QuerySnapshot> snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      'Error: ${snapshot.error}',
                      style: const TextStyle(color: Colors.red),
                    ),
                  );
                }
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(
                    child: Text(
                      'No messages yet. Say hello!',
                      style: TextStyle(color: Colors.white70),
                    ),
                  );
                }

                // Messages are retrieved here
                final messages = snapshot.data!.docs;

                return ListView.builder(
                  reverse: true, // Display latest messages at the bottom
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final messageData =
                        messages[index].data() as Map<String, dynamic>;

                    final messageText = messageData['text'] ?? '';
                    final senderName = messageData['senderName'] ?? 'Unknown';
                    final senderId = messageData['senderId'] ?? '';

                    // Check if the message was sent by the current user
                    final isMe = senderId == _currentUser?.uid;

                    return Align(
                      alignment:
                          isMe ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.symmetric(
                          vertical: 4,
                          horizontal: 8,
                        ),
                        padding: const EdgeInsets.symmetric(
                          vertical: 10,
                          horizontal: 15,
                        ),
                        decoration: BoxDecoration(
                          color:
                              isMe
                                  ? Colors.teal.shade700
                                  : Colors.grey.shade800,
                          borderRadius: BorderRadius.only(
                            topLeft: const Radius.circular(16),
                            topRight: const Radius.circular(16),
                            bottomLeft:
                                isMe
                                    ? const Radius.circular(16)
                                    : const Radius.circular(0),
                            bottomRight:
                                isMe
                                    ? const Radius.circular(0)
                                    : const Radius.circular(16),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.2),
                              spreadRadius: 1,
                              blurRadius: 3,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment:
                              isMe
                                  ? CrossAxisAlignment.end
                                  : CrossAxisAlignment.start,
                          children: [
                            Text(
                              isMe
                                  ? 'You'
                                  : senderName, // Display "You" for current user, otherwise sender's name
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                                color: Colors.white70,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              messageText,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                              ),
                            ),
                            // Optional: Display timestamp (requires formatting)
                            if (messageData['timestamp'] != null)
                              Text(
                                DateFormat('h:mm a').format(
                                  (messageData['timestamp'] as Timestamp)
                                      .toDate(),
                                ),
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: Colors.white54,
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          // Message input field and send button
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    decoration: InputDecoration(
                      hintText: 'Type your message...',
                      hintStyle: const TextStyle(color: Colors.white54),
                      filled: true,
                      fillColor: const Color.fromARGB(80, 255, 254, 254),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(25.0),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 10,
                      ),
                    ),
                    style: const TextStyle(color: Colors.white),
                    maxLines: null, // Allows multiline input
                    keyboardType: TextInputType.multiline,
                  ),
                ),
                const SizedBox(width: 8),
                FloatingActionButton(
                  onPressed: _sendMessage,
                  backgroundColor: Colors.amber,
                  mini: true,
                  child: const Icon(Icons.send, color: Colors.white),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
