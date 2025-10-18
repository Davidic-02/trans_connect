import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:mobile_app/components/user_model.dart';

class FirebaseDataService {
  static final FirebaseDataService _instance = FirebaseDataService._internal();
  factory FirebaseDataService() => _instance;
  FirebaseDataService._internal();

  // Cache variables
  Map<String, List<UserModel>>? _cachedGroupedUsers;
  UserModel? _cachedCurrentUser;
  Map<String, UserModel> _userCache = {};
  Set<String> _deletedUsers = {}; // Track deleted/non-existent users
  DateTime? _lastFetch;

  // Cache duration (5 minutes)
  static const Duration cacheDuration = Duration(minutes: 5);

  // Stream controllers for reactive updates
  final StreamController<Map<String, List<UserModel>>> _groupedUsersController =
  StreamController<Map<String, List<UserModel>>>.broadcast();
  final StreamController<UserModel?> _currentUserController =
  StreamController<UserModel?>.broadcast();

  // Real-time listeners
  Map<StreamSubscription, String> _userListeners = {};
  StreamSubscription? _usersCollectionListener;

  // Getters for streams
  Stream<Map<String, List<UserModel>>> get groupedUsersStream => _groupedUsersController.stream;
  Stream<UserModel?> get currentUserStream => _currentUserController.stream;

  // Check if cache is valid
  bool get _isCacheValid {
    return _lastFetch != null &&
        DateTime.now().difference(_lastFetch!) < cacheDuration &&
        _cachedGroupedUsers != null;
  }

  // Safe stream adding
  void _safeAddToStream<T>(StreamController<T> controller, T value) {
    if (!controller.isClosed) {
      try {
        controller.add(value);
      } catch (e) {
        print('Error adding to stream: $e');
      }
    }
  }

  // Error logging
  void _logError(String methodName, dynamic error, [StackTrace? stackTrace]) {
    print('FirebaseDataService Error in $methodName: $error');
    if (stackTrace != null) {
      print('Stack trace: $stackTrace');
    }
  }

  // Get current user with caching
  Future<UserModel?> getCurrentUser({bool forceRefresh = false}) async {
    if (!forceRefresh && _cachedCurrentUser != null) {
      return _cachedCurrentUser;
    }

    final firebaseUser = FirebaseAuth.instance.currentUser;
    if (firebaseUser == null) return null;

    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(firebaseUser.uid)
          .get();

      if (doc.exists && doc.data() != null) {
        final data = doc.data()!;
        _cachedCurrentUser = UserModel(
          uid: firebaseUser.uid,
          name: data['name'] ?? '',
          role: data['role'] ?? '',
          department: data['department'] ?? '',
          isOnline: data['isOnline'] ?? false,
          profileImageUrl: data['profileImageUrl'],
        );
        _safeAddToStream(_currentUserController, _cachedCurrentUser);
        return _cachedCurrentUser;
      }
    } catch (e, stackTrace) {
      _logError('getCurrentUser', e, stackTrace);
    }
    return null;
  }

  // Get users grouped by department with caching
  Future<Map<String, List<UserModel>>> getUsersGroupedByDepartment({bool forceRefresh = false}) async {
    if (!forceRefresh && _isCacheValid) {
      return _cachedGroupedUsers!;
    }

    try {
      final currentUser = await getCurrentUser();
      if (currentUser == null) return {};

      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .get();

      final Map<String, List<UserModel>> groupedUsers = {};

      for (var doc in snapshot.docs) {
        final data = doc.data();
        if (doc.id == currentUser.uid) continue;

        final user = UserModel(
          uid: doc.id,
          name: data['name'] ?? '',
          role: data['role'] ?? '',
          department: data['department'] ?? '',
          isOnline: data['isOnline'] ?? false,
          profileImageUrl: data['profileImageUrl'],
        );

        _userCache[doc.id] = user;
        // Remove from deleted users if found
        _deletedUsers.remove(doc.id);

        final department = user.department.isNotEmpty ? user.department : 'Other';
        groupedUsers.putIfAbsent(department, () => []);
        groupedUsers[department]!.add(user);
      }

      _cachedGroupedUsers = groupedUsers;
      _lastFetch = DateTime.now();

      _safeAddToStream(_groupedUsersController, groupedUsers);

      return groupedUsers;
    } catch (e, stackTrace) {
      _logError('getUsersGroupedByDepartment', e, stackTrace);
      return _cachedGroupedUsers ?? {};
    }
  }

  // Get user by ID with caching and deleted user tracking
  Future<UserModel?> getUserById(String userId, {bool forceRefresh = false}) async {
    // Check if user is known to be deleted
    if (_deletedUsers.contains(userId)) {
      return null;
    }

    if (!forceRefresh && _userCache.containsKey(userId)) {
      return _userCache[userId];
    }

    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .get();

      if (doc.exists && doc.data() != null) {
        final data = doc.data()!;
        final user = UserModel(
          uid: userId,
          name: data['name'] ?? '',
          role: data['role'] ?? '',
          department: data['department'] ?? '',
          isOnline: data['isOnline'] ?? false,
          profileImageUrl: data['profileImageUrl'],
        );
        _userCache[userId] = user;
        // Remove from deleted users if found
        _deletedUsers.remove(userId);
        return user;
      } else {
        // User document doesn't exist - mark as deleted
        _deletedUsers.add(userId);
        print('User $userId not found - marked as deleted');
      }
    } catch (e, stackTrace) {
      _logError('getUserById', e, stackTrace);
      // On error, consider user as potentially deleted
      _deletedUsers.add(userId);
    }
    return null;
  }

  // Enhanced batch get users by IDs with proper deleted user handling
  Future<Map<String, dynamic>> getUsersByIds(List<String> userIds) async {
    final Map<String, UserModel> users = {};
    final Set<String> notFound = {};

    if (userIds.isEmpty) {
      return {
        'users': users,
        'notFound': notFound,
      };
    }

    // Filter out known deleted users
    final List<String> validIds = userIds
        .where((id) => !_deletedUsers.contains(id))
        .toList();

    // Add cached users to result
    final List<String> uncachedIds = [];
    for (String id in validIds) {
      if (_userCache.containsKey(id)) {
        users[id] = _userCache[id]!;
      } else {
        uncachedIds.add(id);
      }
    }

    // Add known deleted users to notFound
    for (String id in userIds) {
      if (_deletedUsers.contains(id)) {
        notFound.add(id);
      }
    }

    // Fetch uncached users in batches of 10 (Firestore limit)
    for (int i = 0; i < uncachedIds.length; i += 10) {
      final endIndex = i + 10 > uncachedIds.length ? uncachedIds.length : i + 10;
      final batch = uncachedIds.sublist(i, endIndex);

      try {
        final snapshot = await FirebaseFirestore.instance
            .collection('users')
            .where(FieldPath.documentId, whereIn: batch)
            .get();

        // Track which users were found in this batch
        final foundInBatch = <String>{};

        for (var doc in snapshot.docs) {
          if (doc.exists && doc.data().isNotEmpty) {
            final data = doc.data();
            final user = UserModel(
              uid: doc.id,
              name: data['name'] ?? '',
              role: data['role'] ?? '',
              department: data['department'] ?? '',
              isOnline: data['isOnline'] ?? false,
              profileImageUrl: data['profileImageUrl'],
            );
            _userCache[doc.id] = user;
            users[doc.id] = user;
            foundInBatch.add(doc.id);
            // Remove from deleted users if previously marked
            _deletedUsers.remove(doc.id);
          }
        }

        // Mark users not found in this batch as deleted
        final notFoundInBatch = batch.toSet().difference(foundInBatch);
        for (String id in notFoundInBatch) {
          _deletedUsers.add(id);
          notFound.add(id);
          print('User $id not found in batch - marked as deleted');
        }

      } catch (e, stackTrace) {
        _logError('getUsersByIds batch', e, stackTrace);

        // On batch error, try individual fetches
        for (String id in batch) {
          try {
            final user = await getUserById(id, forceRefresh: true);
            if (user != null) {
              users[id] = user;
            } else {
              notFound.add(id);
            }
          } catch (individualError) {
            _logError('getUsersByIds individual fallback', individualError);
            _deletedUsers.add(id);
            notFound.add(id);
          }
        }
      }
    }

    print('getUsersByIds completed: ${users.length} found, ${notFound.length} not found');

    return {
      'users': users,
      'notFound': notFound,
    };
  }

  // Real-time updates
  void startRealTimeUpdates() {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser != null) {
      FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser.uid)
          .snapshots()
          .listen(
            (snapshot) {
          if (snapshot.exists && snapshot.data() != null) {
            final data = snapshot.data()!;
            _cachedCurrentUser = UserModel(
              uid: currentUser.uid,
              name: data['name'] ?? '',
              role: data['role'] ?? '',
              department: data['department'] ?? '',
              isOnline: data['isOnline'] ?? false,
              profileImageUrl: data['profileImageUrl'],
            );
            _safeAddToStream(_currentUserController, _cachedCurrentUser);
          }
        },
        onError: (error) {
          _logError('Real-time current user updates', error);
        },
      );
    }

    _usersCollectionListener = FirebaseFirestore.instance
        .collection('users')
        .snapshots()
        .listen(
          (snapshot) {
        invalidateGroupedUsersCache();
        getUsersGroupedByDepartment(forceRefresh: true);
      },
      onError: (error) {
        _logError('Real-time users collection updates', error);
      },
    );
  }

  void stopRealTimeUpdates() {
    _usersCollectionListener?.cancel();
    _userListeners.forEach((listener, _) => listener.cancel());
    _userListeners.clear();
  }

  // Enhanced cache management
  void clearCache() {
    _cachedGroupedUsers = null;
    _cachedCurrentUser = null;
    _userCache.clear();
    _deletedUsers.clear();
    _lastFetch = null;
    print('Cache cleared completely');
  }

  void invalidateUserCache(String userId) {
    _userCache.remove(userId);
    _deletedUsers.remove(userId); // Give user another chance
  }

  void invalidateCurrentUserCache() {
    _cachedCurrentUser = null;
  }

  void invalidateGroupedUsersCache() {
    _cachedGroupedUsers = null;
    _lastFetch = null;
  }

  void markUserAsDeleted(String userId) {
    _deletedUsers.add(userId);
    _userCache.remove(userId);
    print('User $userId manually marked as deleted');
  }

  void unmarkUserAsDeleted(String userId) {
    _deletedUsers.remove(userId);
    print('User $userId unmarked as deleted');
  }

  Set<String> get deletedUserIds => Set.unmodifiable(_deletedUsers);

  Future<void> refreshCache() async {
    await getUsersGroupedByDepartment(forceRefresh: true);
  }

  // Clean up method for chat references to deleted users
  Future<void> cleanupDeletedUserReferences(String currentUserId) async {
    if (_deletedUsers.isEmpty) return;

    try {
      final chatSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUserId)
          .collection('recentChats')
          .get();

      final batch = FirebaseFirestore.instance.batch();
      int deleteCount = 0;

      for (var doc in chatSnapshot.docs) {
        final data = doc.data();
        final senderId = data['senderId'] as String?;
        final receiverId = data['receiverId'] as String?;

        final otherUserId = senderId == currentUserId ? receiverId : senderId;

        if (otherUserId != null && _deletedUsers.contains(otherUserId)) {
          batch.delete(doc.reference);
          deleteCount++;
        }
      }

      if (deleteCount > 0) {
        await batch.commit();
        print('Cleaned up $deleteCount chat references to deleted users');
      }
    } catch (e, stackTrace) {
      _logError('cleanupDeletedUserReferences', e, stackTrace);
    }
  }

  void dispose() {
    stopRealTimeUpdates();
    if (!_groupedUsersController.isClosed) {
      _groupedUsersController.close();
    }
    if (!_currentUserController.isClosed) {
      _currentUserController.close();
    }
  }
}