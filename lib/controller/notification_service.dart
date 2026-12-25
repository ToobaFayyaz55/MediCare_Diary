import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:medicare_diary/controller/reminder_planner.dart';
import 'package:timezone/timezone.dart' as tz;

/// Lets the store run in tests and on the web, where the phone notification
/// plugin is not available.
abstract class ReminderScheduler {
  bool get isSupported;
  Future<void> init();

  Future<void> requestPermission();

  /// Whether the user currently lets this app show notifications.
  Future<bool> isAllowed();
  Future<void> replaceAll(List<Reminder> reminders);
  Future<void> cancel(int id);
}

ReminderScheduler createReminderScheduler() {
  final onPhone =
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);
  return onPhone ? NotificationService() : const NoReminders();
}

class NoReminders implements ReminderScheduler {
  const NoReminders();

  @override
  bool get isSupported => false;
  @override
  Future<void> init() async {}
  @override
  Future<void> requestPermission() async {}
  @override
  Future<bool> isAllowed() async => true;
  @override
  Future<void> replaceAll(List<Reminder> reminders) async {}
  @override
  Future<void> cancel(int id) async {}
}

class NotificationService implements ReminderScheduler {
  final _plugin = FlutterLocalNotificationsPlugin();

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'medicine_reminders',
      'Medicine reminders',
      channelDescription: 'Alerts when a medicine is due',
      importance: Importance.max,
      priority: Priority.high,
      category: AndroidNotificationCategory.reminder,
    ),
    iOS: DarwinNotificationDetails(),
  );

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  IOSFlutterLocalNotificationsPlugin? get _ios => _plugin
      .resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin
      >();

  @override
  bool get isSupported => true;

  @override
  Future<void> init() async {
    await _plugin.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
  }

  @override
  Future<void> requestPermission() async {
    await _android?.requestNotificationsPermission();
    await _ios?.requestPermissions(alert: true, sound: true);
  }

  @override
  Future<bool> isAllowed() async {
    final android = _android;
    if (android != null) {
      return await android.areNotificationsEnabled() ?? false;
    }
    return (await _ios?.checkPermissions())?.isEnabled ?? false;
  }

  @override
  Future<void> replaceAll(List<Reminder> reminders) async {
    await _plugin.cancelAllPendingNotifications();
    final exact = await _android?.canScheduleExactNotifications() ?? true;
    for (final reminder in reminders) {
      await _plugin.zonedSchedule(
        reminder.id,
        reminder.title,
        reminder.body,
        // Each reminder fires once at a fixed instant, so UTC is enough here.
        tz.TZDateTime.from(reminder.at, tz.UTC),
        _details,
        androidScheduleMode: exact
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  }

  @override
  Future<void> cancel(int id) => _plugin.cancel(id);
}
