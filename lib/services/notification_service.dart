import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz_data;
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:sport_community_finder/repositories/notification_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:permission_handler/permission_handler.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();

  factory NotificationService() {
    return _instance;
  }

  NotificationService._internal();

  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  final SharedPreferences? _prefs = null;
  final String _notificationKey = 'notifications_enabled';

  Future<void> init() async {
    // Initialize timezone
    tz_data.initializeTimeZones();

    // Initialize notification settings
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    final DarwinInitializationSettings initializationSettingsIOS =
        DarwinInitializationSettings(
      requestSoundPermission: true,
      requestBadgePermission: true,
      requestAlertPermission: true,
      onDidReceiveLocalNotification: onDidReceiveLocalNotification,
    );

    const DarwinInitializationSettings initializationSettingsIOSForPermission =
        DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    final InitializationSettings initializationSettings =
        InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsIOS,
    );

    await flutterLocalNotificationsPlugin.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: onNotificationTapped,
    );

    // Request permissions
    if (Platform.isIOS) {
      await flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          );
    } else if (Platform.isAndroid) {
      await flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestPermission();
    }
  }

  Future<bool> requestPermission() async {
    var status = await Permission.notification.request();
    return status.isGranted;
  }

  Future<bool> areNotificationsEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    // Default to true if not set
    return prefs.getBool(_notificationKey) ?? true;
  }

  Future<void> setNotificationsEnabled(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_notificationKey, value);

    if (value) {
      // If enabling, request permissions
      await requestPermission();
    }
  }

  Future<void> scheduleTestNotification() async {
    if (!(await areNotificationsEnabled())) {
      debugPrint('Notifications are disabled');
      return;
    }

    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
      'test_notification_channel',
      'Test Notifications',
      channelDescription: 'This channel is used for test notifications',
      importance: Importance.max,
      priority: Priority.high,
    );

    const NotificationDetails platformDetails = NotificationDetails(
      android: androidDetails,
      iOS: DarwinNotificationDetails(),
    );

    await flutterLocalNotificationsPlugin.show(
      0,
      'Notifications Enabled',
      'You will now receive notifications from FitPal',
      platformDetails,
    );
  }

  void onDidReceiveLocalNotification(
      int id, String? title, String? body, String? payload) {
    // Handle iOS foreground notification
    debugPrint('Received notification: $title');
  }

  void onNotificationTapped(NotificationResponse response) {
    // Handle notification tap
    if (response.payload != null) {
      debugPrint('Notification payload: ${response.payload}');

      // Extract the type and id from the payload
      final parts = response.payload!.split('_');
      if (parts.length >= 2) {
        final type = parts[0];
        final id = parts[1];

        // Here we would typically navigate based on the type and id
        // This would be integrated with your app's navigation system
        // For example:
        /*
        switch (type) {
          case 'chat':
            Get.toNamed('/chat/$id');
            break;
          case 'event':
            Get.toNamed('/event/$id');
            break;
          // etc.
        }
        */
      }
    }
  }

  // Show immediate notification
  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
      'sport_app_channel',
      'Sport App Notifications',
      channelDescription: 'Notifications for sport community app',
      importance: Importance.high,
      priority: Priority.high,
      showWhen: true,
    );

    const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const NotificationDetails notificationDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await flutterLocalNotificationsPlugin.show(
      id,
      title,
      body,
      notificationDetails,
      payload: payload,
    );
  }

  Future<void> handleRsvpNotification({
    required String eventId,
    required String eventName,
    required String status,
    required DateTime eventDate,
    bool scheduleReminder = true,
  }) async {
    try {
      // Show immediate confirmation
      await showNotification(
        id: eventId.hashCode,
        title: 'RSVP $status',
        body: 'You have successfully RSVP\'d to $eventName',
        payload: 'event_$eventId',
      );

      // Schedule reminder if going and requested
      if (status == 'Going' && scheduleReminder) {
        await scheduleEventReminder(
          eventId: eventId.hashCode,
          eventName: eventName,
          eventDateTime: eventDate,
          minutesBefore: 60, // 1 hour before
        );
      }
    } catch (e) {
      debugPrint('Error handling RSVP notification: $e');
    }
  }

  // Schedule event reminder notification
  Future<void> scheduleEventReminder({
    required int eventId,
    required String eventName,
    required DateTime eventDateTime,
    required int minutesBefore,
  }) async {
    final scheduledTime = tz.TZDateTime.from(
      eventDateTime.subtract(Duration(minutes: minutesBefore)),
      tz.local,
    );

    // Skip if the scheduled time is in the past
    if (scheduledTime.isBefore(tz.TZDateTime.now(tz.local))) {
      return;
    }

    // Create notification details
    String timeDescription = '';
    if (minutesBefore == 24 * 60) {
      timeDescription = 'tomorrow';
    } else if (minutesBefore == 60) {
      timeDescription = 'in 1 hour';
    } else if (minutesBefore == 30) {
      timeDescription = 'in 30 minutes';
    }

    final AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
      'event_reminders',
      'Event Reminders',
      channelDescription: 'Reminders for upcoming sports events',
      importance: Importance.high,
      priority: Priority.high,
    );

    final DarwinNotificationDetails iosDetails = DarwinNotificationDetails();

    final NotificationDetails notificationDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await flutterLocalNotificationsPlugin.zonedSchedule(
      eventId,
      'Event Reminder: $eventName',
      'Your event starts $timeDescription',
      scheduledTime,
      notificationDetails,
      androidAllowWhileIdle: true,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      payload: 'event_$eventId',
    );
  }

  // Cancel a specific notification
  Future<void> cancelNotification(int id) async {
    await flutterLocalNotificationsPlugin.cancel(id);
  }

  // Enhanced push notification that also saves to database
  Future<void> sendPushNotification({
    required String userId,
    required String title,
    required String body,
    required Map<String, dynamic> data,
  }) async {
    try {
      // Save notification to database
      String type = data['type'] ?? 'general';
      String relatedId =
          data['chat_id'] ?? data['event_id'] ?? data['community_id'];

      await NotificationRepository.createNotification(
        userId: userId,
        type: type,
        content: body,
        relatedId: relatedId,
      );

      // Generate a unique ID based on userId and timestamp
      final int notificationId =
          int.parse(userId.hashCode.toString().substring(0, 5)) +
              DateTime.now().millisecondsSinceEpoch.remainder(10000);

      // Also send as device notification
      await showNotification(
        id: notificationId,
        title: title,
        body: body,
        payload: '${data['type']}_$relatedId',
      );
    } catch (e) {
      debugPrint('Error sending push notification: $e');
    }
  }

  // Handle community notifications
  Future<void> handleCommunityNotification({
    required String communityId,
    required String communityName,
    required String notificationType,
    required List<String> recipientIds,
  }) async {
    try {
      final repository = NotificationRepository();

      // Create database notification for each recipient
      for (final userId in recipientIds) {
        await NotificationRepository.createCommunityNotification(
          userId: userId,
          communityId: communityId,
          communityName: communityName,
          notificationType: notificationType,
        );
      }

      // Also show device notification to current user if they're a recipient
      if (recipientIds
          .contains(Supabase.instance.client.auth.currentUser?.id)) {
        String title;
        String body;

        switch (notificationType) {
          case 'new_member':
            title = 'New Member';
            body = 'A new member joined $communityName';
            break;
          case 'event_created':
            title = 'New Event';
            body = 'A new event was created in $communityName';
            break;
          default:
            title = 'Community Update';
            body = 'Update for $communityName';
        }

        await showNotification(
          id: communityId.hashCode,
          title: title,
          body: body,
          payload: 'community_$communityId',
        );
      }
    } catch (e) {
      debugPrint('Error handling community notification: $e');
    }
  }
}
