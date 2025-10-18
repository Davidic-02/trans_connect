import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:mobile_app/components/user_model.dart';

Future<Map<String, dynamic>> fetchUsersGroupedByDepartment() async {
  final querySnapshot = await FirebaseFirestore.instance
      .collection('users')
      .get();

  final allUsers = querySnapshot.docs.map((doc) {
    return UserModel.fromMap(doc.data());
  }).toList();

  final Map<String, List<UserModel>> groupedUsers = {};
  for (final user in allUsers) {
    if (!groupedUsers.containsKey(user.department)) {
      groupedUsers[user.department] = [];
    }
    groupedUsers[user.department]!.add(user);
  }

  final currentUid = FirebaseAuth.instance.currentUser?.uid;
  UserModel? currentUser;

  for (final user in allUsers) {
    if (user.uid == currentUid) {
      currentUser = user;
      break;
    }
  }

  if (currentUser == null) {
    print(' No matching user found for UID: $currentUid');
  }

  return {
    'groupedUsers': groupedUsers,
    'currentUser': currentUser,
  };
}
