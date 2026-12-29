import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
  FlutterLocalNotificationsPlugin();

  static bool _initialized = false;

  static bool get _supported =>
      !kIsWeb &&
          defaultTargetPlatform == TargetPlatform.android;

  static Future<void> initialize() async {
    if (!_supported || _initialized) return;

    tz.initializeTimeZones();

    const settings = InitializationSettings(
      android: AndroidInitializationSettings(
        '@mipmap/ic_launcher',
      ),
    );

    await _plugin.initialize(settings);

    final android =
    _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    await android?.requestNotificationsPermission();

    if (await android?.canScheduleExactNotifications() == false) {
      await android?.requestExactAlarmsPermission();
    }

    _initialized = true;
  }

  static Future<void> syncBookings(
      List<dynamic> bookings, {
        required String role,
      }) async {
    if (!_supported) return;

    try {
      await initialize();

      final android =
      _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

      final exact =
          await android?.canScheduleExactNotifications() ?? false;

      final pending = await _plugin.pendingNotificationRequests();

      for (final notification in pending) {
        await _plugin.cancel(notification.id);
      }

      final scheduledSlots = <int>{};

      for (final booking in bookings) {
        if (booking['status'] != 'booked') continue;

        final id = int.parse(
          booking['slot_id'].toString(),
        );

        if (!scheduledSlots.add(id)) continue;

        final start = DateTime.parse(
          '${booking['start_time'].toString().replaceFirst(' ', 'T')}Z',
        );

        final reminder = start.subtract(
          const Duration(hours: 1),
        );

        if (!reminder.isAfter(DateTime.now())) continue;

        final subject = booking['subject_name'];
        final room = booking['room_name'];

        await _plugin.zonedSchedule(
          id,
          'StudyLink Reminder',
          'Your $subject session starts in 1 hour. Room: $room',
          tz.TZDateTime.from(
            reminder,
            tz.getLocation('UTC'),
          ),
          const NotificationDetails(
            android: AndroidNotificationDetails(
              'session_reminders',
              'Session Reminders',
              channelDescription: 'Study session reminders',
              importance: Importance.high,
              priority: Priority.high,
            ),
          ),
          androidScheduleMode: exact
              ? AndroidScheduleMode.exactAllowWhileIdle
              : AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
    } catch (e) {
      debugPrint('Notification error: $e');
    }
  }

  static Future<void> clear() async {
    if (!_supported) return;

    try {
      await _plugin.cancelAll();
    } catch (e) {
      debugPrint('Notification error: $e');
    }
  }
}