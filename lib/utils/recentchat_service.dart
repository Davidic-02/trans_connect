import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mobile_app/components/recents_chat.dart';
class RecentChatsRepository {
  final FirebaseFirestore _firestore;
  RecentChatsRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;
  Stream<List<RecentChat>> watchRecentChats(String userId) {
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('recentChats')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => RecentChat.fromDoc(doc))
          .toList();
    });
  }
}