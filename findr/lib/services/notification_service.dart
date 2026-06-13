import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

/// Handles FCM token registration, topic subscriptions,
/// and foreground/background notification callbacks.
class NotificationService {
  static final NotificationService _instance = NotificationService._();
  factory NotificationService() => _instance;
  NotificationService._();

  final _messaging = FirebaseMessaging.instance;
  final _db = FirebaseFirestore.instance;

  /// Call once when the user is logged in (e.g. from SplashScreen after auth check).
  Future<void> initialize() async {
    // 1. Request permission (iOS requires this)
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    if (settings.authorizationStatus == AuthorizationStatus.denied) {
      debugPrint('[FCM] Notifications denied by user.');
      return;
    }

    // 2. Get and save the FCM token
    await _saveToken();

    // 3. Listen for token refreshes and update Firestore
    _messaging.onTokenRefresh.listen(_updateToken);

    // 4. Subscribe to the global 'new_items' topic
    await _messaging.subscribeToTopic('new_items');
    debugPrint('[FCM] Subscribed to new_items topic.');

    // 5. Handle foreground messages (badge/stream in-app already handles UI updates)
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      debugPrint('[FCM] Foreground message: ${message.notification?.title}');
    });
  }

  Future<void> _saveToken() async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return;

    final token = await _messaging.getToken();
    if (token != null) {
      await _updateToken(token);
    }
  }

  Future<void> _updateToken(String token) async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return;

    await _db.collection('users').doc(userId).update({'fcmToken': token});
    debugPrint('[FCM] Token saved to Firestore.');
  }

  /// Call when user signs out to clean up the token
  Future<void> signOut() async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId != null) {
      await _db.collection('users').doc(userId).update({'fcmToken': FieldValue.delete()});
    }
    await _messaging.unsubscribeFromTopic('new_items');
  }
}
