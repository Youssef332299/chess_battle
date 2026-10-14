import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../navigation/app_navigator.dart';
import '../../screens/tournaments/tournament_details_page.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Android/iOS display notification payloads while the app is backgrounded.
  // Firebase.initializeApp is handled by the app's startup entrypoint.
}

class PushNotificationService {
  PushNotificationService._();
  static final PushNotificationService instance = PushNotificationService._();

  StreamSubscription<User?>? _authSubscription;
  StreamSubscription<String>? _tokenSubscription;
  StreamSubscription<RemoteMessage>? _openedSubscription;
  StreamSubscription<RemoteMessage>? _foregroundSubscription;
  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized || kIsWeb) return;
    _initialized = true;
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    final messaging = FirebaseMessaging.instance;
    await messaging.requestPermission(alert: true, badge: true, sound: true);

    _authSubscription = FirebaseAuth.instance.authStateChanges().listen((user) {
      if (user != null) _saveToken(user.uid);
    });
    _tokenSubscription = messaging.onTokenRefresh.listen((token) async {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid != null) await _saveToken(uid, token: token);
    });
    _openedSubscription = FirebaseMessaging.onMessageOpenedApp.listen(_openMessage);
    _foregroundSubscription = FirebaseMessaging.onMessage.listen((message) {
      final context = appNavigatorKey.currentContext;
      final title = message.notification?.title ?? 'Chess Battle';
      final body = message.notification?.body ?? 'لديك إشعار جديد';
      if (context != null) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(
            content: Text('$title\n$body',style: TextStyle(color: Colors.white),),
            action: SnackBarAction(
              label: 'فتح',
              onPressed: () => _openMessage(message),
            ),
          ),
        );
      }
    });

    final initial = await messaging.getInitialMessage();
    if (initial != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _openMessage(initial));
    }
  }

  Future<void> _saveToken(String uid, {String? token}) async {
    try {
      final value = token ?? await FirebaseMessaging.instance.getToken();
      debugPrint('FCM TOKEN: $value');
      if (value == null || value.isEmpty) return;
      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        'fcmToken': value,
      }, SetOptions(merge: true));
    } catch (error) {
      debugPrint('Unable to save FCM token: $error');
    }
  }

  void _openMessage(RemoteMessage message) {
    final id = (message.data['tournamentId'] ?? '').toString();
    if (id.isEmpty) return;
    final navigator = appNavigatorKey.currentState;
    if (navigator == null) return;
    navigator.push(MaterialPageRoute<void>(
      builder: (_) => TournamentDetailsPage(tournamentId: id),
    ));
  }

  Future<void> dispose() async {
    await _authSubscription?.cancel();
    await _tokenSubscription?.cancel();
    await _openedSubscription?.cancel();
    await _foregroundSubscription?.cancel();
  }
}
