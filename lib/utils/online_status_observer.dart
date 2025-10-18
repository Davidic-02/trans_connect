import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/widgets.dart';
import 'package:firebase_database/firebase_database.dart';

class OnlineStatusObserver with WidgetsBindingObserver {
  final String uid;
  final _db = FirebaseDatabase.instance.ref();

  OnlineStatusObserver(this.uid);

  void start() {
    WidgetsBinding.instance.addObserver(this);
    _setOnline();
  }

  void stop() {
    WidgetsBinding.instance.removeObserver(this);
    _setOffline();
  }

  void _setOnline() async {
    final rtdbRef = _db.child('status/$uid');

    // 🟢 Step 1: Setup onDisconnect handler and wait for it
    await rtdbRef.onDisconnect().set({'isOnline': false});

    // 🟢 Step 2: Now safely mark online
    await rtdbRef.set({'isOnline': true});

    // Firestore update (not required to await unless you need to wait)
    FirebaseFirestore.instance.collection('users').doc(uid).update({
      'isOnline': true,
      'lastSeen': FieldValue.serverTimestamp(), // Update lastSeen when coming online too
    });

    print('✅ ONLINE: RTDB + Firestore updated for $uid');
  }

  void _setOffline() {
    // ❌ Don't call .set() here – let onDisconnect handle it
    // Just update Firestore with offline status and lastSeen
    FirebaseFirestore.instance.collection('users').doc(uid).update({
      'isOnline': false,
      'lastSeen': FieldValue.serverTimestamp(), // 🔥 This was missing!
    });

    print('🛑 OFFLINE: Firestore updated for $uid only');
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    print('🔄 App lifecycle changed to: $state');

    if (state == AppLifecycleState.resumed) {
      _setOnline();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached ||
        state == AppLifecycleState.inactive) {
      _setOffline();
    }
  }
}