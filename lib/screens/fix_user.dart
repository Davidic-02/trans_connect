import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class UserFixScreen extends HookWidget {
  const UserFixScreen({super.key});

  Future<void> updateAllUsers() async {
    final users = await FirebaseFirestore.instance.collection('users').get();
    for (var doc in users.docs) {
      await doc.reference.update({
        'isOnline': true,
        'isTypingTo': null,
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = useState(false);
    final isSuccess = useState(false);

    return Scaffold(
      appBar: AppBar(title: const Text('Fix Users')),
      body: Center(
        child: isLoading.value
            ? const CircularProgressIndicator()
            : isSuccess.value
            ? const Text('✅ Updated successfully!')
            : ElevatedButton(
          onPressed: () async {
            isLoading.value = true;
            await updateAllUsers();
            isLoading.value = false;
            isSuccess.value = true;
          },
          child: const Text('Run User Fix'),
        ),
      ),
    );
  }
}
// Run this once to update existing users
Future<void> updateExistingUsers() async {
  final users = await FirebaseFirestore.instance.collection('users').get();

  for (var doc in users.docs) {
    await doc.reference.update({
      'role': 'user', // Set default role
      'isActive': true, // Set default active status
    });
  }
}