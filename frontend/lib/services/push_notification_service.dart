import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import 'api_service.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {}

class PushNotificationService {
  PushNotificationService._();
  static final PushNotificationService instance = PushNotificationService._();

  final ApiService _apiService = ApiService();
  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;

    try {
      await Firebase.initializeApp();
    } catch (_) {
      // Firebase config missing or not set up for this build flavor.
      return;
    }

    try {
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(alert: true, badge: true, sound: true);

      final token = await messaging.getToken();
      if (token != null && token.isNotEmpty) {
        await _registerToken(token);
      }

      FirebaseMessaging.instance.onTokenRefresh.listen((token) async {
        if (token.isNotEmpty) await _registerToken(token);
      });

      FirebaseMessaging.onMessage.listen((_) async {
        // Notifications history is backend-driven; refresh can be done in screen if open.
      });
      _initialized = true;
    } catch (_) {
      // Keep app functional even if push setup fails.
    }
  }

  Future<void> _registerToken(String token) async {
    try {
      await _apiService.post('/notifications/device-token', {
        'token': token,
        'platform': 'android',
        'meta': jsonEncode({'source': 'flutter'}),
      });
    } catch (_) {
      // Ignore registration errors silently; API may reject when user is logged out.
    }
  }
}
