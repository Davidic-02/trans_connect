import 'package:cloud_firestore/cloud_firestore.dart';

class RecentChat {
  /// Firestore doc id (in your app this is the other user's id)
  final String id;
  final String senderId;
  final String receiverId;
  final String text;          // last message text
  final DateTime? timestamp;  // last message time
  final int unreadCount;

  RecentChat({
    required this.id,
    required this.senderId,
    required this.receiverId,
    required this.text,
    required this.timestamp,
    required this.unreadCount,
  });

  factory RecentChat.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    final ts = data['timestamp'];
    DateTime? time;
    if (ts is Timestamp) {
      time = ts.toDate();
    } else if (ts is String) {
      time = DateTime.tryParse(ts);
    } else if (ts is DateTime) {
      time = ts;
    }

    return RecentChat(
      id: doc.id,
      senderId: (data['senderId'] ?? '').toString(),
      receiverId: (data['receiverId'] ?? '').toString(),
      text: (data['text'] ?? '').toString(),
      timestamp: time,
      unreadCount: (data['unreadCount'] ?? 0) is int
          ? data['unreadCount'] as int
          : int.tryParse('${data['unreadCount']}') ?? 0,
    );
  }
}
