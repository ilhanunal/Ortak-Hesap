import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../app/settings.dart';

/// Shows system notifications. The app only talks to this interface; tests
/// use a fake, phones and browsers use [PluginNotifier].
abstract class Notifier {
  /// True when the system can fire a repeating reminder while the app is
  /// closed (Android). Elsewhere reminders only appear while the app is open.
  bool get canSchedule;

  /// Is showing notifications allowed right now?
  Future<bool> isAllowed();

  /// Asks the user for permission. Call it from a tap: browsers ignore
  /// requests that do not come from a user action.
  Future<bool> requestPermission();

  Future<void> show({
    required int id,
    required String title,
    required String body,
    bool reminder = false,
  });

  /// Shows [title] / [body] again every [interval] until [cancel]led.
  Future<void> scheduleRepeating({
    required int id,
    required String title,
    required String body,
    required ReminderInterval interval,
  });

  Future<void> cancel(int id);
}

/// [Notifier] for Android (local notifications) and for the web (service
/// worker notifications), both through flutter_local_notifications.
class PluginNotifier implements Notifier {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  Future<void>? _initialized;

  bool get _android =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  AndroidFlutterLocalNotificationsPlugin? get _androidPlugin => _plugin
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  WebFlutterLocalNotificationsPlugin? get _webPlugin => _plugin
      .resolvePlatformSpecificImplementation<WebFlutterLocalNotificationsPlugin>();

  Future<void> _init() => _initialized ??= _plugin
      .initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        ),
      )
      .then((_) {});

  @override
  bool get canSchedule => _android;

  @override
  Future<bool> isAllowed() async {
    try {
      if (kIsWeb) {
        return _webPlugin?.permissionStatus == WebNotificationPermission.granted;
      }
      if (_android) {
        await _init();
        return await _androidPlugin?.areNotificationsEnabled() ?? false;
      }
    } catch (e) {
      debugPrint('notification permission check: $e');
    }
    return false;
  }

  @override
  Future<bool> requestPermission() async {
    try {
      await _init();
      if (kIsWeb) {
        return await _webPlugin?.requestNotificationsPermission() ?? false;
      }
      if (_android) {
        return await _androidPlugin?.requestNotificationsPermission() ?? false;
      }
    } catch (e) {
      debugPrint('notification permission request: $e');
    }
    return false;
  }

  NotificationDetails _details({required bool reminder}) => NotificationDetails(
        android: AndroidNotificationDetails(
          reminder ? 'reminders' : 'activity',
          reminder ? 'Reminders' : 'Group activity',
          channelDescription: reminder
              ? 'Debt and credit reminders'
              : 'New expenses, payments and members',
          importance: Importance.high,
          priority: Priority.high,
        ),
        web: const WebNotificationDetails(),
      );

  @override
  Future<void> show({
    required int id,
    required String title,
    required String body,
    bool reminder = false,
  }) async {
    try {
      await _init();
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: _details(reminder: reminder),
      );
    } catch (e) {
      debugPrint('showing a notification: $e');
    }
  }

  @override
  Future<void> scheduleRepeating({
    required int id,
    required String title,
    required String body,
    required ReminderInterval interval,
  }) async {
    if (!canSchedule || interval == ReminderInterval.off) return;
    try {
      await _init();
      await _plugin.periodicallyShow(
        id: id,
        title: title,
        body: body,
        repeatInterval: interval == ReminderInterval.daily
            ? RepeatInterval.daily
            : RepeatInterval.weekly,
        notificationDetails: _details(reminder: true),
        // Inexact: needs no special permission; may be a little late.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } catch (e) {
      debugPrint('scheduling a reminder: $e');
    }
  }

  @override
  Future<void> cancel(int id) async {
    try {
      await _init();
      await _plugin.cancel(id: id);
    } catch (e) {
      debugPrint('cancelling a notification: $e');
    }
  }
}
