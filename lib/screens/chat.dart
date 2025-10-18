import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter/material.dart';
import 'package:mobile_app/components/user_model.dart';
import 'package:mobile_app/components/message_model.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mobile_app/utils/online_status_observer.dart';
import 'package:firebase_database/firebase_database.dart';
import 'dart:async';

String getChatId(String user1Id, String user2Id) {
  return user1Id.hashCode <= user2Id.hashCode
      ? '${user1Id}_$user2Id'
      : '${user2Id}_$user1Id';
}

Future<void> markMessagesAsRead(String chatId, String currentUserId, String otherUserId) async {
  try {
    await FirebaseFirestore.instance
        .collection('users')
        .doc(currentUserId)
        .collection('recentChats')
        .doc(otherUserId)
        .update({'unreadCount': 0});

    final unreadMessages = await FirebaseFirestore.instance
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .where('receiverId', isEqualTo: currentUserId)
        .where('isRead', isEqualTo: false)
        .get();

    final batch = FirebaseFirestore.instance.batch();
    for (var doc in unreadMessages.docs) {
      batch.update(doc.reference, {'isRead': true});
    }
    if (unreadMessages.docs.isNotEmpty) {
      await batch.commit();
    }
  } catch (e) {
    print('Error marking messages as read: $e');
  }
}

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
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: Colors.green,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.green.withOpacity(0.3),
                      blurRadius: 3,
                      spreadRadius: 1,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              const Text(
                'Online',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          );
        } else {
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
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: Colors.white38,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    lastSeenText,
                    style: const TextStyle(
                      color: Colors.white60,
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                    ),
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

class Chat extends HookWidget {
  final UserModel user;
  final String currentUserId;

  const Chat({super.key, required this.user, required this.currentUserId});

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser!;
    final observerRef = useRef<OnlineStatusObserver?>(null);

    useEffect(() {
      final receiverId = user.uid;
      final chatId = getChatId(currentUserId, receiverId);

      markMessagesAsRead(chatId, currentUserId, user.uid);

      observerRef.value = OnlineStatusObserver(currentUser.uid);
      observerRef.value!.start();

      return () {
        observerRef.value?.stop();
        FirebaseFirestore.instance
            .collection('users')
            .doc(currentUserId)
            .update({'isTyping': false});
      };
    }, []);

    final typingTimer = useRef<Timer?>(null);
    final scrollController = useScrollController();

    String _formatTimestamp(DateTime time) {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final messageDate = DateTime(time.year, time.month, time.day);

      if (messageDate == today) {
        final hour = time.hour.toString().padLeft(2, '0');
        final minute = time.minute.toString().padLeft(2, '0');
        return '$hour:$minute';
      } else if (messageDate == today.subtract(const Duration(days: 1))) {
        return 'Yesterday';
      } else {
        return '${time.day}/${time.month}/${time.year}';
      }
    }

    final messageController = useTextEditingController();
    final receiverId = user.uid;
    final chatId = getChatId(currentUserId, receiverId);

    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: Column(
        children: [
          // Enhanced Header
          Container(
            padding: EdgeInsets.only(
              left: 30,
              right: 30,
              top: MediaQuery.of(context).padding.top + 40,
              bottom: 20,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.only(bottomLeft: Radius.circular(20),bottomRight: Radius.circular(20)),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.blue.shade600,
                  Colors.blue.shade700,
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.blue.withOpacity(0.3),
                  offset: const Offset(0, 2),
                  blurRadius: 8,
                ),
              ],
            ),
            child: SafeArea(
              top: false,
              child: Column(
                children: [
                  Row(
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.arrow_back,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      // User Avatar

                     // const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user.name,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 4),
                            ChatHeaderStatusIndicator(uid: user.uid),
                          ],
                        ),
                      ),
                      // More options
                      GestureDetector(
                        onTap: () {
                          // Add more options functionality
                        },
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.more_vert,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Messages Area
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.grey[50],
              ),
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('chats')
                    .doc(chatId)
                    .collection('messages')
                    .orderBy('timestamp', descending: true)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.blue),
                      ),
                    );
                  }

                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.chat_bubble_outline,
                            size: 80,
                            color: Colors.grey[400],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No messages yet',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey[600],
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Start the conversation!',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[500],
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  final docs = snapshot.data!.docs;

                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (scrollController.hasClients) {
                      scrollController.animateTo(
                        scrollController.position.minScrollExtent,
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeOut,
                      );
                    }
                  });

                  return StreamBuilder<DocumentSnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('users')
                        .doc(user.uid)
                        .snapshots(),
                    builder: (context, typingSnapshot) {
                      bool isTyping = false;

                      if (typingSnapshot.hasData && typingSnapshot.data!.exists) {
                        final data = typingSnapshot.data!.data() as Map<String, dynamic>;
                        isTyping = data['isTyping'] ?? false;
                      }

                      final totalItems = docs.length + (isTyping ? 1 : 0);

                      return ListView.builder(
                        controller: scrollController,
                        reverse: true,
                        padding: const EdgeInsets.all(16),
                        itemCount: totalItems,
                        itemBuilder: (context, index) {
                          // Typing indicator
                          if (isTyping && index == 0) {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 16),
                              child: Row(
                                children: [
                                  Container(
                                    width: 35,
                                    height: 35,
                                    decoration: BoxDecoration(
                                      color: Colors.grey[300],
                                      shape: BoxShape.circle,
                                    ),
                                    child: Center(
                                      child: Text(
                                        user.name.isNotEmpty ? user.name[0].toUpperCase() : 'U',
                                        style: TextStyle(
                                          color: Colors.grey[600],
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: const BorderRadius.only(
                                        topLeft: Radius.circular(20),
                                        topRight: Radius.circular(20),
                                        bottomRight: Radius.circular(20),
                                        bottomLeft: Radius.circular(4),
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.grey.withOpacity(0.1),
                                          offset: const Offset(0, 1),
                                          blurRadius: 3,
                                        ),
                                      ],
                                    ),
                                    child: const TypingIndicator(),
                                  ),
                                ],
                              ),
                            );
                          }

                          // Regular messages
                          final messageIndex = isTyping ? index - 1 : index;
                          final data = docs[messageIndex].data() as Map<String, dynamic>;
                          final isMe = data['senderId'] == currentUserId;
                          final text = data['text'] ?? '';
                          final timestampRaw = data['timestamp'];
                          DateTime timestamp;

                          if (timestampRaw is Timestamp) {
                            timestamp = timestampRaw.toDate();
                          } else if (timestampRaw is String) {
                            timestamp = DateTime.tryParse(timestampRaw) ?? DateTime.now();
                          } else {
                            timestamp = DateTime.now();
                          }

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: Row(
                              mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                if (!isMe) ...[
                                  Container(
                                    width: 35,
                                    height: 35,
                                    decoration: BoxDecoration(
                                      color: Colors.blue[100],
                                      shape: BoxShape.circle,
                                    ),
                                    child: Center(
                                      child: Text(
                                        user.name.isNotEmpty ? user.name[0].toUpperCase() : 'U',
                                        style: TextStyle(
                                          color: Colors.blue[700],
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                ],
                                Flexible(
                                  child: Column(
                                    crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                        decoration: BoxDecoration(
                                          gradient: isMe
                                              ? LinearGradient(
                                            colors: [Colors.blue[600]!, Colors.blue[700]!],
                                          )
                                              : null,
                                          color: isMe ? null : Colors.white,
                                          borderRadius: BorderRadius.only(
                                            topLeft: const Radius.circular(20),
                                            topRight: const Radius.circular(20),
                                            bottomLeft: Radius.circular(isMe ? 20 : 4),
                                            bottomRight: Radius.circular(isMe ? 4 : 20),
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: isMe
                                                  ? Colors.blue.withOpacity(0.3)
                                                  : Colors.grey.withOpacity(0.1),
                                              offset: const Offset(0, 2),
                                              blurRadius: 4,
                                            ),
                                          ],
                                        ),
                                        child: Text(
                                          text,
                                          style: TextStyle(
                                            color: isMe ? Colors.white : Colors.grey[800],
                                            fontSize: 16,
                                            height: 1.3,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 4),
                                        child: Text(
                                          _formatTimestamp(timestamp),
                                          style: TextStyle(
                                            color: Colors.grey[500],
                                            fontSize: 11,
                                            fontWeight: FontWeight.w400,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (isMe) ...[
                                  const SizedBox(width: 12),
                                  Container(
                                    width: 35,
                                    height: 35,
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [Colors.blue[600]!, Colors.blue[700]!],
                                      ),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Center(
                                      child: Icon(
                                        Icons.person,
                                        color: Colors.white,
                                        size: 18,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          );
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ),

          // Enhanced Input Area
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.1),
                  offset: const Offset(0, -1),
                  blurRadius: 10,
                ),
              ],
            ),
            child: SafeArea(
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(25),
                        border: Border.all(color: Colors.grey[300]!),
                      ),
                      child: TextField(
                        controller: messageController,
                        onChanged: (value) async {
                          final isCurrentlyTyping = value.trim().isNotEmpty;

                          await FirebaseFirestore.instance
                              .collection('users')
                              .doc(currentUserId)
                              .update({'isTyping': isCurrentlyTyping});

                          typingTimer.value?.cancel();

                          if (isCurrentlyTyping) {
                            typingTimer.value = Timer(const Duration(seconds: 2), () async {
                              await FirebaseFirestore.instance
                                  .collection('users')
                                  .doc(currentUserId)
                                  .update({'isTyping': false});
                            });
                          }
                        },
                        maxLines: null,
                        decoration: const InputDecoration(
                          hintText: 'Type a message...',
                          hintStyle: TextStyle(color: Colors.grey),
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.blue[600]!, Colors.blue[700]!],
                      ),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.blue.withOpacity(0.3),
                          offset: const Offset(0, 2),
                          blurRadius: 4,
                        ),
                      ],
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.send_rounded, color: Colors.white),
                      onPressed: () async {
                        final text = messageController.text.trim();
                        if (text.isNotEmpty) {
                          messageController.clear();
                          await FirebaseFirestore.instance
                              .collection('users')
                              .doc(currentUserId)
                              .update({'isTyping': false});

                          typingTimer.value?.cancel();

                          try {
                            await FirebaseFirestore.instance
                                .collection('chats')
                                .doc(chatId)
                                .collection('messages')
                                .add({
                              'senderId': currentUserId,
                              'receiverId': receiverId,
                              'text': text,
                              'timestamp': FieldValue.serverTimestamp(),
                              'isRead': false,
                            });

                            await FirebaseFirestore.instance
                                .collection('users')
                                .doc(currentUserId)
                                .collection('recentChats')
                                .doc(receiverId)
                                .set({
                              'senderId': currentUserId,
                              'receiverId': receiverId,
                              'text': text,
                              'timestamp': FieldValue.serverTimestamp(),
                              'unreadCount': 0,
                            });

                            final receiverChatRef = FirebaseFirestore.instance
                                .collection('users')
                                .doc(receiverId)
                                .collection('recentChats')
                                .doc(currentUserId);

                            final receiverChatDoc = await receiverChatRef.get();
                            final currentUnreadCount = receiverChatDoc.exists
                                ? (receiverChatDoc.data()?['unreadCount'] ?? 0)
                                : 0;

                            await receiverChatRef.set({
                              'senderId': currentUserId,
                              'receiverId': receiverId,
                              'text': text,
                              'timestamp': FieldValue.serverTimestamp(),
                              'unreadCount': currentUnreadCount + 1,
                            });

                          } catch (e) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: const Text('Failed to send message'),
                                backgroundColor: Colors.red[400],
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          }
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class TypingIndicator extends HookWidget {
  const TypingIndicator({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = useAnimationController(
      duration: const Duration(milliseconds: 1400),
    )..repeat();

    return AnimatedBuilder(
      animation: controller,
      builder: (_, __) => Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(3, (index) {
          final animValue = (controller.value * 3 - index * 0.5).clamp(0.0, 1.0);
          final opacity = animValue <= 0.5 ? animValue * 2 : (1 - animValue) * 2;

          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2.0),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: Colors.grey.withOpacity(opacity),
                shape: BoxShape.circle,
              ),
            ),
          );
        }),
      ),
    );
  }
}