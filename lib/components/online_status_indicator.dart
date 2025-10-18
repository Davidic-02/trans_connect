// Create this custom widget for your chat header:

import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ChatHeaderStatusIndicator extends StatelessWidget {
  final String uid;

  const ChatHeaderStatusIndicator({super.key, required this.uid});

  @override
  Widget build(BuildContext context) {
    final ref = FirebaseDatabase.instance.ref('status/$uid');

    return StreamBuilder<DatabaseEvent>(
      stream: ref.onValue,
      builder: (context, snapshot) {
        bool isOnline = false;

        if (snapshot.hasData && snapshot.data?.snapshot.value != null) {
          final data = snapshot.data!.snapshot.value as Map?;
          isOnline = data?['isOnline'] == true;
        }

        if (isOnline) {
          return Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: Colors.green,
                  shape: BoxShape.circle,
                ),
              ),
              SizedBox(width: 4),
              Text(
                'Online',
                style: TextStyle(color: Colors.white, fontSize: 12),
              ),
            ],
          );
        } else {
          // Show last seen from Firestore when offline
          return StreamBuilder<DocumentSnapshot>(
            stream: FirebaseFirestore.instance
                .collection('users')
                .doc(uid)
                .snapshots(),
            builder: (context, firestoreSnapshot) {
              String lastSeenText = 'Offline';

              if (firestoreSnapshot.hasData && firestoreSnapshot.data!.exists) {
                final userData = firestoreSnapshot.data!.data() as Map<String, dynamic>;
                final lastSeen = userData['lastSeen'];

                if (lastSeen != null) {
                  DateTime lastSeenTime;
                  if (lastSeen is Timestamp) {
                    lastSeenTime = lastSeen.toDate();
                  } else if (lastSeen is String) {
                    lastSeenTime = DateTime.tryParse(lastSeen) ?? DateTime.now();
                  } else {
                    lastSeenTime = DateTime.now();
                  }

                  final now = DateTime.now();
                  final difference = now.difference(lastSeenTime);

                  if (difference.inMinutes < 1) {
                    lastSeenText = 'Last seen just now';
                  } else if (difference.inHours < 1) {
                    lastSeenText = 'Last seen ${difference.inMinutes}m ago';
                  } else if (difference.inDays < 1) {
                    lastSeenText = 'Last seen ${difference.inHours}h ago';
                  } else {
                    lastSeenText = 'Last seen ${difference.inDays}d ago';
                  }
                }
              }

              return Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: Colors.grey,
                      shape: BoxShape.circle,
                    ),
                  ),
                  SizedBox(width: 4),
                  Text(
                    lastSeenText,
                    style: TextStyle(color: Colors.grey[300], fontSize: 12),
                  ),
                ],
              );
            },
          );
        }
      },
    );
  }
}

// Then in your chat widget, replace the current status section with:
//ChatHeaderStatusIndicator(uid: user.uid),