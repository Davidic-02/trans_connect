import 'package:flutter_local_notifications_plus/flutter_local_notifications_plus.dart';
import 'package:flutter/material.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _flutterLocalNotificationsPlugin =
  FlutterLocalNotificationsPlugin();

  /// Initialize local notifications
  static Future<void> init(
      {Function(String?)? onSelectNotification}) async {
    // Android init
    const AndroidInitializationSettings androidInit =
    AndroidInitializationSettings('@mipmap/ic_launcher');

    // iOS init
    const DarwinInitializationSettings iosInit = DarwinInitializationSettings();

    // Combine both
    const InitializationSettings initSettings = InitializationSettings(
      android: androidInit,
      iOS: iosInit,
    );

    await _flutterLocalNotificationsPlugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        // Called when user taps the notification
        final payload = response.payload;
        if (onSelectNotification != null) {
          onSelectNotification(payload);
        }
      },
    );
  }

  /// Show a local notification with payload
  static Future<void> showNotification({
    required String title,
    required String body,
    String? payload, // ✅ added payload
  }) async {
    const AndroidNotificationDetails androidDetails =
    AndroidNotificationDetails(
      'default_channel_id',
      'General Notifications',
      importance: Importance.max,
      priority: Priority.high,
    );

    const NotificationDetails platformDetails = NotificationDetails(
      android: androidDetails,
      iOS: DarwinNotificationDetails(),
    );

    await _flutterLocalNotificationsPlugin.show(
      0, // notification id
      title,
      body,
      platformDetails,
      payload: payload, // ✅ now supports payload
    );
  }
}
