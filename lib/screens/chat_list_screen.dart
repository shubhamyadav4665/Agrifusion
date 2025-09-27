import 'package:agrifusion/services/chat_service.dart';
import 'package:agrifusion/screens/chat_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class ChatListScreen extends StatefulWidget {
  const ChatListScreen({super.key});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  final ChatService _chatService = ChatService();
  final FirebaseAuth _auth = FirebaseAuth.instance;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("My Chats"),
        backgroundColor: Colors.green,
      ),
      body: _buildChatList(),
    );
  }

  Widget _buildChatList() {
    // Check if user is logged in
    if (_auth.currentUser == null) {
      return const Center(child: Text("Please login to see your chats."));
    }

    return StreamBuilder<QuerySnapshot>(
      stream: _chatService.getChatRoomsStream(_auth.currentUser!.uid),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(child: Text("Something went wrong..."));
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(child: Text("No chats yet. Start a conversation!"));
        }

        return ListView(
          children: snapshot.data!.docs
              .map((doc) => _buildChatListItem(doc))
              .toList(),
        );
      },
    );
  }

  Widget _buildChatListItem(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    
    // Safely extract other user's details
    List<dynamic> participants = data['participants'] ?? [];
    String otherUserEmail = "User";
    String otherUserId = "";
    String currentUserEmail = _auth.currentUser!.email ?? "";

    if (participants.length == 2) {
      Map<String, dynamic> user1 = participants[0];
      Map<String, dynamic> user2 = participants[1];
      
      if (user1['email'] == currentUserEmail) {
        otherUserEmail = user2['email'] ?? 'User';
        otherUserId = user2['uid'] ?? '';
      } else {
        otherUserEmail = user1['email'] ?? 'User';
        otherUserId = user1['uid'] ?? '';
      }
    }

    return ListTile(
      leading: const CircleAvatar(
        child: Icon(Icons.person),
      ),
      title: Text(otherUserEmail),
      subtitle: Text(
        data['last_message'] ?? "",
        overflow: TextOverflow.ellipsis,
      ),
      onTap: () {
        if (otherUserId.isNotEmpty) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ChatScreen(
                receiverEmail: otherUserEmail,
                receiverId: otherUserId,
              ),
            ),
          );
        }
      },
    );
  }
}