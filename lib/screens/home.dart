import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:mobile_app/components/user_model.dart';
import 'package:mobile_app/screens/chat.dart';
import 'package:mobile_app/screens/search_staff.dart';
import 'package:mobile_app/utils/firebase_data_service.dart';
import 'package:mobile_app/utils/online_status_observer.dart';
import 'package:flutter/services.dart';

class Home extends HookWidget {
  const Home({super.key});

  @override
  Widget build(BuildContext context) {
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
    );

    final dataService = FirebaseDataService();
    final currentUser = useState<UserModel?>(null);
    final observerRef = useRef<OnlineStatusObserver?>(null);
    final searchQuery = useState<String>("");
    final isLoadingInitial = useState(true);

    useEffect(() {
      Future<void> loadData() async {
        try {
          final user = await dataService.getCurrentUser();
          currentUser.value = user;

          final uid = user?.uid;
          if (uid != null) {
            observerRef.value = OnlineStatusObserver(uid);
            observerRef.value!.start();
          }
        } catch (e) {
          print('Error loading user data: $e');
        } finally {
          isLoadingInitial.value = false;
        }
      }

      loadData();

      final subscription = FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        print("📩 Notification received in foreground");

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  Icon(Icons.message, color: Colors.white, size: 20),
                  SizedBox(width: 8),
                  Expanded(child: Text(message.notification?.title ?? "New message")),
                ],
              ),
              backgroundColor: Colors.green,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              duration: const Duration(seconds: 3),
            ),
          );
        }
      });

      return () {
        observerRef.value?.stop();
        subscription.cancel();
      };
    }, []);

    if (isLoadingInitial.value || currentUser.value == null) {
      return Scaffold(
        backgroundColor: Colors.grey[50],
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 20,
                      offset: Offset(0, 10),
                    ),
                  ],
                ),
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.blue),
                  strokeWidth: 3,
                ),
              ),
              SizedBox(height: 24),
              Text(
                'Loading your chats...',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey[600],
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: CustomScrollView(
        slivers: [
          // Modern App Bar with gradient
          SliverAppBar(
            automaticallyImplyLeading: false,
            expandedHeight: 140,
            floating: false,
            pinned: true,
            elevation: 0,
            backgroundColor: Colors.transparent,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.blue.shade400,
                      Colors.blue.shade600,
                    ],
                  ),
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(30),
                    bottomRight: Radius.circular(30),
                  ),
                ),
                child: SafeArea(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20, vertical: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Welcome back,',
                                    style: TextStyle(
                                      color: Colors.white.withOpacity(0.9),
                                      fontSize: 16,
                                      fontWeight: FontWeight.w400,
                                    ),
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    currentUser.value?.name ?? 'User',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 24,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(50),
                              ),
                              child: CircleAvatar(
                                radius: 25,
                                backgroundColor: Colors.white,
                                backgroundImage: currentUser.value?.profileImageUrl != null
                                    ? NetworkImage(currentUser.value!.profileImageUrl!)
                                    : null,
                                child: currentUser.value?.profileImageUrl == null
                                    ? Text(
                                  (currentUser.value?.name ?? 'U').substring(0, 1).toUpperCase(),
                                  style: TextStyle(
                                    color: Colors.blue,
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                  ),
                                )
                                    : null,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Search Bar
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.08),
                      blurRadius: 10,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: TextField(
                  onChanged: (value) => searchQuery.value = value,
                  decoration: InputDecoration(
                    hintText: "Search conversations...",
                    hintStyle: TextStyle(color: Colors.grey[400]),
                    prefixIcon: Icon(Icons.search, color: Colors.grey[400], size: 22),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                    suffixIcon: searchQuery.value.isNotEmpty
                        ? IconButton(
                      icon: Icon(Icons.clear, color: Colors.grey[400], size: 20),
                      onPressed: () => searchQuery.value = "",
                    )
                        : null,
                  ),
                ),
              ),
            ),
          ),

          // Chat List
          SliverToBoxAdapter(
            child: OptimizedChatList(
              currentUser: currentUser.value!,
              searchQuery: searchQuery.value,
              dataService: dataService,
            ),
          ),

          // Bottom padding
          SliverToBoxAdapter(
            child: SizedBox(height: 100),
          ),
        ],
      ),
    );
  }
}

// Completely rewritten chat list to handle deleted users properly
class OptimizedChatList extends HookWidget {
  final UserModel currentUser;
  final String searchQuery;
  final FirebaseDataService dataService;

  const OptimizedChatList({
    super.key,
    required this.currentUser,
    required this.searchQuery,
    required this.dataService,
  });

  @override
  Widget build(BuildContext context) {
    final cachedUsers = useState<Map<String, UserModel>>({});
    final loadingUsers = useState<Set<String>>({});
    final deletedUsers = useState<Set<String>>({});
    final isMounted = useIsMounted();

    return StreamBuilder(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser.uid)
          .collection('recentChats')
          .orderBy('timestamp', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Container(
            height: 200,
            child: Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.blue),
              ),
            ),
          );
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return _buildEmptyState(context);
        }

        final allChats = snapshot.data!.docs;

        // Filter out chats with deleted users
        final validChats = allChats.where((chat) {
          final isSender = chat['senderId'] == currentUser.uid;
          final otherUserId = isSender ? chat['receiverId'] : chat['senderId'];
          return !deletedUsers.value.contains(otherUserId);
        }).toList();

        // Load missing users after build completes
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (isMounted()) {
            _loadMissingUsers(validChats, cachedUsers, loadingUsers, deletedUsers, isMounted);
          }
        });

        return Container(
          margin: EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: EdgeInsets.all(20),
                child: Row(
                  children: [
                    Icon(Icons.chat, color: Colors.blue, size: 24),
                    SizedBox(width: 8),
                    Text(
                      'Recent Chats',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey[800],
                      ),
                    ),
                    Spacer(),
                    Text(
                      '${validChats.length}',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[500],
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: validChats.length,
                itemBuilder: (context, index) {
                  final chat = validChats[index];
                  return _buildChatTile(
                    chat,
                    cachedUsers.value,
                    loadingUsers.value,
                    searchQuery,
                    context,
                  );
                },
              ),
              SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  void _loadMissingUsers(
      List<QueryDocumentSnapshot> recentChats,
      ValueNotifier<Map<String, UserModel>> cachedUsers,
      ValueNotifier<Set<String>> loadingUsers,
      ValueNotifier<Set<String>> deletedUsers,
      bool Function() isMounted,
      ) {
    final userIds = <String>[];

    for (var chat in recentChats) {
      final isSender = chat['senderId'] == currentUser.uid;
      final otherUserId = isSender ? chat['receiverId'] : chat['senderId'];

      if (!cachedUsers.value.containsKey(otherUserId) &&
          !loadingUsers.value.contains(otherUserId) &&
          !deletedUsers.value.contains(otherUserId)) {
        userIds.add(otherUserId);
      }
    }

    if (userIds.isNotEmpty && isMounted()) {
      // Mark users as loading to prevent duplicate requests
      loadingUsers.value = {...loadingUsers.value, ...userIds};

      // Load users asynchronously
      dataService.getUsersByIds(userIds).then((result) {
        if (!isMounted()) return;

        final loadedUsers = result['users'] as Map<String, UserModel>;
        final notFoundUsers = result['notFound'] as Set<String>;

        // Update cached users
        if (loadedUsers.isNotEmpty) {
          cachedUsers.value = {...cachedUsers.value, ...loadedUsers};
        }

        // Mark not found users as deleted
        if (notFoundUsers.isNotEmpty) {
          deletedUsers.value = {...deletedUsers.value, ...notFoundUsers};
          print('Users marked as deleted: $notFoundUsers');
          _cleanupDeletedUserChats(notFoundUsers);
        }

        // Remove from loading state
        loadingUsers.value = loadingUsers.value.difference(userIds.toSet());
      }).catchError((e) {
        if (!isMounted()) return;

        print('Error loading users: $e');
        // On error, mark all as deleted to prevent retry loops
        deletedUsers.value = {...deletedUsers.value, ...userIds.toSet()};
        loadingUsers.value = loadingUsers.value.difference(userIds.toSet());
        _cleanupDeletedUserChats(userIds.toSet());
      });
    }
  }

  void _cleanupDeletedUserChats(Set<String> deletedUserIds) {
    FirebaseFirestore.instance
        .collection('users')
        .doc(currentUser.uid)
        .collection('recentChats')
        .get()
        .then((snapshot) {
      final batch = FirebaseFirestore.instance.batch();
      int deletedCount = 0;

      for (var doc in snapshot.docs) {
        final isSender = doc['senderId'] == currentUser.uid;
        final otherUserId = isSender ? doc['receiverId'] : doc['senderId'];

        if (deletedUserIds.contains(otherUserId)) {
          batch.delete(doc.reference);
          deletedCount++;
        }
      }

      if (deletedCount > 0) {
        batch.commit().then((_) {
          print('Cleaned up $deletedCount chat references to deleted users');
        }).catchError((e) {
          print('Error cleaning up deleted user chats: $e');
        });
      }
    }).catchError((e) {
      print('Error fetching chats for cleanup: $e');
    });
  }

  Widget _buildChatTile(
      QueryDocumentSnapshot chat,
      Map<String, UserModel> users,
      Set<String> loadingUsers,
      String searchQuery,
      BuildContext context,
      ) {
    final isSender = chat['senderId'] == currentUser.uid;
    final otherUserId = isSender ? chat['receiverId'] : chat['senderId'];
    final otherUser = users[otherUserId];
    final isLoading = loadingUsers.contains(otherUserId);
    final lastMessage = chat['text'] ?? '';
    final timestamp = chat['timestamp'] as Timestamp?;
    final unreadCount = chat.data() != null &&
        (chat.data() as Map<String, dynamic>).containsKey('unreadCount')
        ? chat['unreadCount'] as int? ?? 0
        : 0;

    // Show loading placeholder while user data is being fetched
    if (otherUser == null && isLoading) {
      return Container(
        padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Row(
          children: [
            CircleAvatar(
              radius: 25,
              backgroundColor: Colors.grey[200],
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 16,
                    width: 120,
                    decoration: BoxDecoration(
                      color: Colors.grey[200],
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  SizedBox(height: 8),
                  Container(
                    height: 12,
                    width: 200,
                    decoration: BoxDecoration(
                      color: Colors.grey[200],
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    // If user is null and not loading, skip this tile
    if (otherUser == null) {
      return SizedBox.shrink();
    }

    // Filter by search query
    if (searchQuery.isNotEmpty &&
        !otherUser.name.toLowerCase().contains(searchQuery.toLowerCase())) {
      return SizedBox.shrink();
    }

    String formattedTime = '';
    if (timestamp != null) {
      final dateTime = timestamp.toDate();
      final now = DateTime.now();
      final difference = now.difference(dateTime);

      if (difference.inDays > 0) {
        formattedTime = "${difference.inDays}d";
      } else if (difference.inHours > 0) {
        formattedTime = "${difference.inHours}h";
      } else if (difference.inMinutes > 0) {
        formattedTime = "${difference.inMinutes}m";
      } else {
        formattedTime = "now";
      }
    }

    return Container(
      margin: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: Colors.transparent,
      ),
      child: ListTile(
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Stack(
          children: [
            CircleAvatar(
              radius: 25,
              backgroundColor: Colors.grey[200],
              backgroundImage: (otherUser.profileImageUrl != null &&
                  otherUser.profileImageUrl!.isNotEmpty)
                  ? NetworkImage(otherUser.profileImageUrl!)
                  : null,
              child: (otherUser.profileImageUrl == null ||
                  otherUser.profileImageUrl!.isEmpty)
                  ? Text(
                otherUser.name.isNotEmpty
                    ? otherUser.name.substring(0, 1).toUpperCase()
                    : 'U',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue,
                ),
              )
                  : null,
            ),
            if (otherUser.isOnline)
              Positioned(
                right: 2,
                bottom: 2,
                child: Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: Colors.green,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                ),
              ),
          ],
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                otherUser.name,
                style: TextStyle(
                  fontWeight: unreadCount > 0 ? FontWeight.bold : FontWeight.w600,
                  fontSize: 16,
                  color: Colors.grey[800],
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (unreadCount > 0)
              Container(
                margin: const EdgeInsets.only(left: 8),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.blue,
                  borderRadius: BorderRadius.circular(12),
                ),
                constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
                child: Text(
                  unreadCount > 99 ? '99+' : '$unreadCount',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            SizedBox(width: 8),
            Text(
              formattedTime,
              style: TextStyle(
                fontSize: 12,
                color: unreadCount > 0 ? Colors.blue : Colors.grey[500],
                fontWeight: unreadCount > 0 ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ],
        ),
        subtitle: Padding(
          padding: EdgeInsets.only(top: 4),
          child: Text(
            lastMessage,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontWeight: unreadCount > 0 ? FontWeight.w500 : FontWeight.normal,
              color: unreadCount > 0 ? Colors.grey[700] : Colors.grey[600],
              fontSize: 14,
            ),
          ),
        ),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => Chat(
                user: otherUser,
                currentUserId: currentUser.uid,
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 20),
      padding: EdgeInsets.all(40),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.blue.withOpacity(0.1),
              borderRadius: BorderRadius.circular(50),
            ),
            child: Icon(
              Icons.chat_bubble_outline,
              size: 50,
              color: Colors.blue,
            ),
          ),
          SizedBox(height: 24),
          Text(
            'Start Your First\nConversation!',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.grey[800],
              height: 1.3,
            ),
          ),
          SizedBox(height: 12),
          Text(
            'Connect with your colleagues and start chatting',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey[600],
            ),
          ),
          SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const SearchStaff(),
                ),
              );
            },
            icon: Icon(Icons.person_add, size: 20),
            label: Text('Find Colleagues', style: TextStyle(fontSize: 16)),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
              foregroundColor: Colors.white,
              padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 2,
            ),
          ),
        ],
      ),
    );
  }
}