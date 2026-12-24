import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../../core/providers/core_providers.dart';
import '../data/notification_repository.dart';

const _androidChannelId = 'field_service_alerts';
const _androidChannelName = 'Field Service Alerts';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Background messages with a notification payload are displayed by the OS automatically.
  try {
    await Firebase.initializeApp();
  } catch (_) {}
}

/// Manages Firebase Cloud Messaging (Android + iOS) token registration, foreground banners,
/// and deep-link navigation on tap. No-ops safely on unsupported platforms or when Firebase
/// native config (`google-services.json` / `GoogleService-Info.plist`) is not present yet.
class PushNotificationService {
  final Ref _ref;
  final ApiClient _apiClient;
  final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  bool _firebaseReady = false;
  String? _currentToken;
  StreamSubscription<String>? _tokenSub;
  StreamSubscription<RemoteMessage>? _foregroundSub;
  StreamSubscription<RemoteMessage>? _openedSub;
  GoRouter? _router;

  PushNotificationService(this._ref, this._apiClient);

  static bool get isSupportedPlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  String get _platformName =>
      defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android';

  Future<bool> _ensureInitialized() async {
    if (_initialized) return _firebaseReady;
    _initialized = true;
    if (!isSupportedPlatform) return false;

    try {
      await Firebase.initializeApp();
      _firebaseReady = true;
    } catch (e) {
      debugPrint('FCM skipped (Firebase not configured): $e');
      _firebaseReady = false;
      return false;
    }

    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings();
    await _localNotifications.initialize(
      const InitializationSettings(android: androidInit, iOS: iosInit),
      onDidReceiveNotificationResponse: (details) => _navigateTo(details.payload),
    );

    const channel = AndroidNotificationChannel(
      _androidChannelId,
      _androidChannelName,
      description: 'Reminders, approvals, and performance alerts',
      importance: Importance.high,
    );
    await _localNotifications
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);

    await FirebaseMessaging.instance.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );

    _foregroundSub = FirebaseMessaging.onMessage.listen(_onForegroundMessage);
    _openedSub = FirebaseMessaging.onMessageOpenedApp.listen(
      (msg) => _navigateTo(msg.data['route']?.toString()),
    );

    final initial = await FirebaseMessaging.instance.getInitialMessage();
    if (initial != null) {
      _navigateTo(initial.data['route']?.toString());
    }

    return true;
  }

  /// Requests permission, fetches the FCM token, and registers it with the backend.
  Future<void> syncDeviceToken(GoRouter router) async {
    _router = router;
    if (!await _ensureInitialized()) return;

    try {
      final messaging = FirebaseMessaging.instance;
      final perm = await messaging.requestPermission();
      if (perm.authorizationStatus == AuthorizationStatus.denied) return;

      final token = await messaging.getToken();
      if (token != null && token.isNotEmpty) {
        await _registerToken(token);
      }

      _tokenSub ??= messaging.onTokenRefresh.listen((newToken) {
        if (newToken.isNotEmpty) {
          _registerToken(newToken);
        }
      });
    } catch (e) {
      debugPrint('FCM token sync error: $e');
    }
  }

  Future<void> _registerToken(String token) async {
    _currentToken = token;
    try {
      await _apiClient.post(
        ApiEndpoints.devices,
        data: {'token': token, 'platform': _platformName},
      );
    } catch (e) {
      debugPrint('Failed to register device token: $e');
    }
  }

  /// Removes the current device token from the backend on sign-out.
  Future<void> unregisterDeviceToken() async {
    final token = _currentToken;
    _currentToken = null;
    if (token == null || token.isEmpty) return;
    try {
      await _apiClient.delete(ApiEndpoints.deviceByToken(token));
    } catch (_) {}
  }

  Future<void> _onForegroundMessage(RemoteMessage message) async {
    _ref.invalidate(unreadNotificationCountProvider);
    _ref.invalidate(notificationInboxProvider);

    final notif = message.notification;
    final title = notif?.title ?? message.data['title']?.toString() ?? 'Field Service';
    final body = notif?.body ?? message.data['body']?.toString() ?? '';
    final route = message.data['route']?.toString();

    await _localNotifications.show(
      message.hashCode,
      title,
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          _androidChannelId,
          _androidChannelName,
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      payload: route,
    );
  }

  void _navigateTo(String? route) {
    if (route == null || !route.startsWith('/') || route.startsWith('//')) return;
    _router?.go(route);
  }

  void dispose() {
    _tokenSub?.cancel();
    _foregroundSub?.cancel();
    _openedSub?.cancel();
  }
}

final pushServiceProvider = Provider<PushNotificationService>((ref) {
  final service = PushNotificationService(ref, ref.watch(apiClientProvider));
  ref.onDispose(service.dispose);
  return service;
});
