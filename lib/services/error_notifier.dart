import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Shows on-device notifications for authentication errors on mobile.
/// On web there is no device notification area, so the in-app error banner
/// shown by [showAuthError] is the visible feedback.
class ErrorNotifier {
  ErrorNotifier._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static Future<void>? _initializing;
  static bool _pushEnabled = true;
  static int _nextNotificationId = 1;

  static void setPushEnabled(bool enabled) => _pushEnabled = enabled;

  static Future<void> initialize() => _initializing ??= _initializeOnce();

  static Future<void> _initializeOnce() async {
    if (kIsWeb) return;
    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const darwinSettings = DarwinInitializationSettings();
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: androidSettings,
        iOS: darwinSettings,
      ),
    );
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
    await _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >()
        ?.requestPermissions(alert: true, badge: true, sound: true);
  }

  static Future<void> showAuthError(String message) async {
    if (kIsWeb || !_pushEnabled) return;
    try {
      await initialize();
      await _plugin.show(
        id: _nextNotificationId++,
        title: 'SeatNix sign-in',
        body: message,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'auth_errors',
            'Sign-in alerts',
            channelDescription: 'Alerts about incorrect sign-in details.',
            importance: Importance.high,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
          ),
          iOS: DarwinNotificationDetails(),
        ),
      );
    } catch (_) {
      // In-app feedback is always shown even if the device notification fails.
    }
  }
}
