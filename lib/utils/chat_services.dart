import 'package:cloud_firestore/cloud_firestore.dart';

Future<void> sendMessageToFirestore({
  required String senderId,
  required String receiverId,
  required String text,
}) async {
  final chatId = getChatId(senderId, receiverId);
  final timestamp = FieldValue.serverTimestamp();

  final messageData = {
    'senderId': senderId,
    'receiverId': receiverId,
    'text': text,
    'timestamp': timestamp,
  };

  final messageRef = FirebaseFirestore.instance
      .collection('chats')
      .doc(chatId)
      .collection('messages')
      .doc();

  final recentSenderRef = FirebaseFirestore.instance
      .collection('users')
      .doc(senderId)
      .collection('recentChats')
      .doc(chatId);

  final recentReceiverRef = FirebaseFirestore.instance
      .collection('users')
      .doc(receiverId)
      .collection('recentChats')
      .doc(chatId);

  await FirebaseFirestore.instance.runTransaction((transaction) async {
    // 1. Save the message
    transaction.set(messageRef, messageData);

    // 2. Update sender's recentChats (always 0 unread for sender)
    transaction.set(recentSenderRef, {
      'chatId': chatId,
      'otherUserId': receiverId,
      'lastMessage': text,
      'timestamp': timestamp,
      'unreadCount': 0,
    }, SetOptions(merge: true));

    // 3. Update receiver's recentChats (increment unreadCount)
    transaction.set(recentReceiverRef, {
      'chatId': chatId,
      'otherUserId': senderId,
      'lastMessage': text,
      'timestamp': timestamp,
      'unreadCount': FieldValue.increment(1),
    }, SetOptions(merge: true));
  });
}

String getChatId(String user1, String user2) {
  return (user1.compareTo(user2) < 0)
      ? '${user1}_$user2'
      : '${user2}_$user1';
}

Future<void> markChatAsRead({
  required String userId,
  required String chatId,
}) async {
  final recentChatRef = FirebaseFirestore.instance
      .collection('users')
      .doc(userId)
      .collection('recentChats')
      .doc(chatId);

  await recentChatRef.update({
    'unreadCount': 0,
  });
}
