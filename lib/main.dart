import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import 'package:mobile_app/screens/chat.dart';
import 'package:mobile_app/screens/landing.dart';
import 'package:mobile_app/screens/main_screen.dart';
import 'package:mobile_app/utils/fcm_service.dart';
import 'package:mobile_app/utils/notification_service.dart';

import 'firebase_options.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Configure App Check
  if (kDebugMode) {
    await FirebaseAppCheck.instance.activate(
      androidProvider: AndroidProvider.debug,
      appleProvider: AppleProvider.debug,
    );
    print('Firebase App Check activated in DEBUG mode');
  } else {
    await FirebaseAppCheck.instance.activate(
      androidProvider: AndroidProvider.playIntegrity,
      appleProvider: AppleProvider.appAttest,
    );
    print('Firebase App Check activated in PRODUCTION mode');
  }

  // Initialize Firebase Messaging
  FirebaseMessaging messaging = FirebaseMessaging.instance;

  NotificationSettings settings = await messaging.requestPermission(
    alert: true,
    badge: true,
    sound: true,
  );
  print('User granted permission: ${settings.authorizationStatus}');

  if (Platform.isIOS) {
    String? apnsToken = await messaging.getAPNSToken();
    print("APNS Token: $apnsToken");
  }

  String? token = await messaging.getToken();
  print("FCM Token: $token");
  listenForTokenRefresh();

  // Initialize local notifications
  await NotificationService.init(
    onSelectNotification: (payload) {
      if (payload != null) {
        navigatorKey.currentState?.pushNamed(payload);
      }
    },
  );

  // Foreground notifications
  FirebaseMessaging.onMessage.listen((RemoteMessage message) {
    print("Foreground message: ${message.notification?.title}");
    NotificationService.showNotification(
      title: message.notification?.title ?? "No Title",
      body: message.notification?.body ?? "No Body",
      payload: message.data['route'] ?? '/main',
    );
  });

  // Background / tapped notifications
  FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
    print("Notification tapped: ${message.data}");
    navigatorKey.currentState?.pushNamed(message.data['route'] ?? '/main');
  });

  // Terminated state (cold start)
  RemoteMessage? initialMessage =
  await FirebaseMessaging.instance.getInitialMessage();
  if (initialMessage != null) {
    print("App opened from notification: ${initialMessage.data}");
    navigatorKey.currentState
        ?.pushNamed(initialMessage.data['route'] ?? '/main');
  }

  runApp(const MyApp());
}

/// The main app widget
class MyApp extends HookWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      title: 'Davidic App',
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.deepPurple,
      ),
      home: const LandingScreen(), // 👈 Auth gate decides Landing or MainScreen
      onGenerateRoute: (settings) {
        if (settings.name == '/chat') {
          final args = settings.arguments as Map<String, dynamic>? ?? {};
          return MaterialPageRoute(
            builder: (context) => Chat(
              user: args['user'],
              currentUserId: args['currentUserId'],
            ),
          );
        }

        if (settings.name == '/main') {
          return MaterialPageRoute(
            builder: (context) => const MainScreen(),
          );
        }

        return null;
      },
    );
  }
}

/// AuthGate checks login state and directs user accordingly
