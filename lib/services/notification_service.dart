import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_application_in_queue_mac/app_navigation.dart';
import 'package:flutter_application_in_queue_mac/bottom_navigation.dart';
import 'package:flutter_application_in_queue_mac/details_order.dart';
import 'package:flutter_application_in_queue_mac/firebase_options.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

const _queueDetailTypes = {
  'queue_joined',
  'queue_near_turn',
  'queue_turn',
  'queue_accepted',
};

const _channelUpdatesId = 'queue_updates';
const _channelTurnId = 'queue_turn';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
}

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  String? _currentToken;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    if (!Platform.isAndroid) {
      return;
    }

    await _initLocalNotifications();
    await _requestAndroidPermission();
    await _syncTokenForCurrentUser();

    FirebaseAuth.instance.authStateChanges().listen((user) async {
      if (user == null) {
        await _removeCurrentDeviceToken();
      } else {
        await _syncTokenForCurrentUser();
      }
    });

    _messaging.onTokenRefresh.listen((token) async {
      _currentToken = token;
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        await _saveToken(user.uid, token);
      }
    });

    // Foreground: show a system-style notification.
    FirebaseMessaging.onMessage.listen(_showForegroundNotification);

    // App opened from background via notification tap.
    FirebaseMessaging.onMessageOpenedApp.listen(_handleMessage);

    // App launched from terminated state via notification tap.
    final initialMessage = await _messaging.getInitialMessage();
    if (initialMessage != null) {
      _handleMessage(initialMessage);
    }
  }

  Future<void> _initLocalNotifications() async {
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidInit);

    await _localNotifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (response) {
        final payload = response.payload;
        if (payload == null || payload.isEmpty) return;
        try {
          final data = jsonDecode(payload) as Map<String, dynamic>;
          _navigateFromNotification(
            type: data['type']?.toString() ?? '',
            restaurantId: data['restaurantId']?.toString() ?? '',
            memberId: data['memberId']?.toString() ?? '',
          );
        } catch (_) {}
      },
    );

    final androidPlugin = _localNotifications.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    await androidPlugin?.createNotificationChannel(
      const AndroidNotificationChannel(
        _channelUpdatesId,
        'Queue Updates',
        description: 'Queue join and status updates',
        importance: Importance.high,
      ),
    );

    await androidPlugin?.createNotificationChannel(
      const AndroidNotificationChannel(
        _channelTurnId,
        'Your Turn',
        description: 'Alerts when it is your turn in the queue',
        importance: Importance.high,
      ),
    );
  }

  Future<void> _requestAndroidPermission() async {
    await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    final androidPlugin = _localNotifications.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.requestNotificationsPermission();
  }

  Future<void> _syncTokenForCurrentUser() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final token = await _messaging.getToken();
      if (token == null || token.isEmpty) return;

      _currentToken = token;
      await _saveToken(user.uid, token);
    } catch (_) {}
  }

  String _tokenDocId(String token) {
    return '${token.hashCode.abs()}_${token.length}';
  }

  Future<void> _saveToken(String userId, String token) async {
    final docId = _tokenDocId(token);
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .collection('fcmTokens')
          .doc(docId)
          .set({
        'token': token,
        'platform': 'android',
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (_) {}
  }

  Future<void> clearTokenForSignOut() async {
    await _removeCurrentDeviceToken();
  }

  Future<void> _removeCurrentDeviceToken() async {
    final token = _currentToken;
    if (token == null) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final docId = _tokenDocId(token);
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('fcmTokens')
          .doc(docId)
          .delete()
          .catchError((_) {});
    }

    try {
      await _messaging.deleteToken();
    } catch (_) {}

    _currentToken = null;
  }

  Future<void> _showForegroundNotification(RemoteMessage message) async {
    final notification = message.notification;
    final title = notification?.title ?? message.data['title']?.toString();
    final body = notification?.body ?? message.data['body']?.toString();
    if (title == null && body == null) return;

    final type = message.data['type']?.toString() ?? '';
    final channelId =
        type == 'queue_turn' ? _channelTurnId : _channelUpdatesId;

    final androidDetails = AndroidNotificationDetails(
      channelId,
      channelId == _channelTurnId ? 'Your Turn' : 'Queue Updates',
      channelDescription: 'Queue notifications',
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
    );

    await _localNotifications.show(
      message.hashCode,
      title ?? 'In Queue',
      body ?? '',
      NotificationDetails(android: androidDetails),
      payload: jsonEncode(message.data),
    );
  }

  void _handleMessage(RemoteMessage message) {
    final data = message.data;
    if (data.isEmpty) return;

    final type = data['type']?.toString() ?? '';
    final restaurantId = data['restaurantId']?.toString() ?? '';
    final memberId = data['memberId']?.toString() ?? '';

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _navigateFromNotification(
        type: type,
        restaurantId: restaurantId,
        memberId: memberId,
      );
    });
  }

  void _navigateFromNotification({
    required String type,
    required String restaurantId,
    required String memberId,
  }) {
    final navigator = appNavigatorKey.currentState;
    if (navigator == null) return;

    if (_queueDetailTypes.contains(type) &&
        restaurantId.isNotEmpty &&
        memberId.isNotEmpty) {
      navigator.pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => const MainNavigationPage(initialIndex: 0),
        ),
        (route) => false,
      );
      navigator.push(
        MaterialPageRoute(
          builder: (_) => OrderDetailsPage(
            restaurantId: restaurantId,
            memberId: memberId,
          ),
        ),
      );
      return;
    }

    if (type == 'queue_removed' || type == 'queue_cancelled') {
      navigator.pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => const MainNavigationPage(initialIndex: 0),
        ),
        (route) => false,
      );
    }
  }
}
