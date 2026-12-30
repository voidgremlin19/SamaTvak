import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Keeps the device reminder in sync with the user's preference.
abstract class ReminderService {
  /// The default keeps [requestPermission] false so app start never prompts.
  Future<void> sync({required bool enabled, bool requestPermission = false});
}

/// Used by tests and platforms without notification support.
class NoopReminderService implements ReminderService {
  const NoopReminderService();

  @override
  Future<void> sync({
    required bool enabled,
    bool requestPermission = false,
  }) async {}
}

/// Schedules one local notification each day at 09:00 device time.
/// Works offline and sends no data to any server.
class LocalReminderService implements ReminderService {
  LocalReminderService({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const _id = 1001;
  static const _channelId = 'daily_reminder';
  static const _channelName = 'Daily check-in';
  static const _channelDescription =
      'One daily reminder to check your skin.';
  static const _hour = 9;
  static const _minute = 0;

  final FlutterLocalNotificationsPlugin _plugin;
  Future<void>? _initFuture;
  bool _timezoneReady = false;

  Future<void> _ensureInitialized() {
    return _initFuture ??= () async {
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestSoundPermission: false,
            requestBadgePermission: false,
          ),
        ),
      );
    }();
  }

  Future<bool?> _requestPermission() async {
    if (defaultTargetPlatform == TargetPlatform.android) {
      return _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.requestNotificationsPermission();
    } else if (defaultTargetPlatform == TargetPlatform.iOS) {
      return _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >()
          ?.requestPermissions(alert: true, badge: true, sound: true);
    }
    return null;
  }

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDescription,
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
    ),
    iOS: DarwinNotificationDetails(),
  );

  Future<tz.TZDateTime> _nextReminder() async {
    if (!_timezoneReady) {
      tzdata.initializeTimeZones();
      try {
        final info = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(info.identifier));
      } catch (_) {
        // Fall back to the default local zone if the lookup fails.
      }
      _timezoneReady = true;
    }
    final now = tz.TZDateTime.now(tz.local);
    var next = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      _hour,
      _minute,
    );
    if (!next.isAfter(now)) {
      next = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day + 1,
        _hour,
        _minute,
      );
    }
    return next;
  }

  @override
  Future<void> sync({
    required bool enabled,
    bool requestPermission = false,
  }) async {
    if (kIsWeb) return;
    try {
      await _ensureInitialized();
      await _plugin.cancel(id: _id);
      await _plugin.cancel(id: _id + 1);
      if (!enabled) return;
      if (requestPermission) {
        final granted = await _requestPermission();
        if (granted == false) return;
        await _plugin.show(
          id: _id + 1,
          title: 'Daily reminders on',
          body:
              "We'll nudge you each morning at 9:00. Change this anytime in Settings.",
          notificationDetails: _details,
        );
      }
      await _plugin.zonedSchedule(
        id: _id,
        title: 'Time for your daily check-in',
        body: "How's your skin feeling today? A quick scan keeps your curve on track.",
        scheduledDate: await _nextReminder(),
        notificationDetails: _details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } catch (_) {
      // Reminder setup must never block the app.
    }
  }
}
