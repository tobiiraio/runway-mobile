import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest_all.dart' as tz;

class NotificationService {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  static Future<void> init() async {
    if (_initialized) return;
    tz.initializeTimeZones();

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    await _plugin.initialize(
      const InitializationSettings(android: android, iOS: ios),
    );

    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();

    _initialized = true;
  }

  // Stable int id from trackId string so we can cancel/reschedule by id.
  static int _idFor(String trackId) => trackId.hashCode.abs() % 100000;

  static Future<void> scheduleDaily({
    required String trackId,
    required String trackTitle,
    required int hour,
    required int minute,
  }) async {
    await init();
    final id = _idFor(trackId);

    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }

    await _plugin.zonedSchedule(
      id,
      'Time for $trackTitle',
      'Tap to log your session',
      scheduled,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'runway_reminders',
          'Track Reminders',
          channelDescription: 'Daily reminders to log time on your tracks',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  static Future<void> cancel(String trackId) async {
    await _plugin.cancel(_idFor(trackId));
  }

  static Future<void> rescheduleAll(List<({String id, String title, int? reminderHour, int? reminderMinute})> tracks) async {
    await init();
    for (final t in tracks) {
      if (t.reminderHour != null && t.reminderMinute != null) {
        await scheduleDaily(
          trackId: t.id,
          trackTitle: t.title,
          hour: t.reminderHour!,
          minute: t.reminderMinute!,
        );
      } else {
        await cancel(t.id);
      }
    }
  }
}
