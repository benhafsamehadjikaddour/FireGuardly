import 'package:flutter/services.dart';
import 'api_service.dart';
// Local notifications keep the existing channel and presentation without Firebase.
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/foundation.dart';

class FirebaseMessagingService {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;
  static bool _monitoring = false;
  static const _channel = MethodChannel('fireguardly/local_monitor');

  static Future<void> startMonitoring(String code) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android || code.isEmpty) return;
    try {
      await _channel.invokeMethod('start', {
        'url': '${ApiService.baseUrl}get-sensor-data/${Uri.encodeComponent(code)}/',
      });
      _monitoring = true;
    } on PlatformException catch (e) {
      debugPrint('Local background monitor unavailable: $e');
    } on MissingPluginException {
      // Widget tests and platforms without the native Android service use foreground alerts.
    }
  }

  static Future<void> stopMonitoring() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _channel.invokeMethod('stop');
    } on MissingPluginException {
      // No native service is running in widget tests.
    } finally {
      _monitoring = false;
    }
  }

  static Future<void> initialize() async {
    if (kIsWeb || (defaultTargetPlatform != TargetPlatform.android &&
        defaultTargetPlatform != TargetPlatform.iOS)) {
      return;
    }
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
    );
    await _plugin.initialize(settings);
    _ready = true;
  }

  static Future<void> showDanger(String title, String body) async {
    if (!_ready || _monitoring) return;
    await _plugin.show(0, title, body, const NotificationDetails(
      android: AndroidNotificationDetails('high_importance_channel',
          'High Importance Notifications', importance: Importance.max,
          priority: Priority.high),
      iOS: DarwinNotificationDetails(),
    ));
  }
}
