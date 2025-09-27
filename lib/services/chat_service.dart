import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ChatService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Stream<QuerySnapshot> getChatRoomsStream(String userId) {
    return _firestore
        .collection('chats')
        .where('participant_uids', arrayContains: userId)
        .orderBy('last_message_timestamp', descending: true)
        .snapshots();
  }

  Future<void> sendMessage(String receiverId, String receiverEmail, String message) async {
    final String currentUserId = _auth.currentUser!.uid;
    final String? currentUserEmail = _auth.currentUser!.email;
    final Timestamp timestamp = Timestamp.now();

    Map<String, dynamic> newMessage = {
      'senderId': currentUserId,
      'senderEmail': currentUserEmail,
      'receiverId': receiverId,
      'message': message,
      'timestamp': timestamp,
    };

    List<String> ids = [currentUserId, receiverId];
    ids.sort();
    String chatRoomId = ids.join('_');

    await _firestore.collection('chats').doc(chatRoomId).set({
      'participants': [
        {'uid': currentUserId, 'email': currentUserEmail},
        {'uid': receiverId, 'email': receiverEmail}
      ],
      'participant_uids': [currentUserId, receiverId],
      'last_message': message,
      'last_message_timestamp': timestamp,
    }, SetOptions(merge: true));


    await _firestore
        .collection('chats')
        .doc(chatRoomId)
        .collection('messages')
        .add(newMessage);
  }

  Stream<QuerySnapshot> getMessages(String userId, String otherUserId) {
    List<String> ids = [userId, otherUserId];
    ids.sort();
    String chatRoomId = ids.join('_');

    return _firestore
        .collection('chats')
        .doc(chatRoomId)
        .collection('messages')
        .orderBy('timestamp', descending: false)
        .snapshots();
  }
}