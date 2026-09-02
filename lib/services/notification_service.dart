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

const _queueDetailTypes = {
  'queue_near_turn',
  'queue_turn',
  'queue_accepted',
};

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
  bool _initialized = false;
  String? _currentToken;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    if (!Platform.isAndroid) {
      return;
    }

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

    FirebaseMessaging.onMessageOpenedApp.listen(_handleMessage);
    final initialMessage = await _messaging.getInitialMessage();
    if (initialMessage != null) {
      _handleMessage(initialMessage);
    }
  }

  Future<void> _requestAndroidPermission() async {
    await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
  }

  Future<void> _syncTokenForCurrentUser() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final token = await _messaging.getToken();
    if (token == null || token.isEmpty) return;

    _currentToken = token;
    await _saveToken(user.uid, token);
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
        'platform': Platform.isAndroid ? 'android' : 'ios',
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (_) {}
  }

  Future<void> clearTokenForSignOut() async {
    await _removeCurrentDeviceToken();
  }

  Future<void> _removeCurrentDeviceToken() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || _currentToken == null) return;

    final docId = _tokenDocId(_currentToken!);
    await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('fcmTokens')
        .doc(docId)
        .delete()
        .catchError((_) {});

    _currentToken = null;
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
          builder: (_) => OrderDetailsPage(
            restaurantId: restaurantId,
            memberId: memberId,
          ),
        ),
        (route) => false,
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
