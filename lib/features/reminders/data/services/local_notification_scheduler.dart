import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/features/reminders/data/timezone/time_zone_gateway.dart';
import 'package:expiro/features/reminders/domain/expiry_reminder.dart';
import 'package:expiro/features/reminders/domain/notification_scheduler.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as timezone_data;
import 'package:timezone/timezone.dart' as timezone;

/// Schedules expiry notifications through the native plugin with a device timezone conversion.
final class LocalNotificationScheduler implements NotificationScheduler {
  /// Creates a scheduler around mockable plugin and timezone dependencies.
  LocalNotificationScheduler({
    required FlutterLocalNotificationsPlugin plugin,
    required TimeZoneGateway timeZoneGateway,
  }) : _plugin = plugin,
       _timeZoneGateway = timeZoneGateway;

  static const String _channelId = 'expiry_reminders';
  final FlutterLocalNotificationsPlugin _plugin;
  final TimeZoneGateway _timeZoneGateway;
  bool _initialized = false;

  @override
  Future<Result<void, NotificationFailure>> cancel(String reminderId) async {
    try {
      await _plugin.cancel(_notificationId(reminderId));
      return const Success<void, NotificationFailure>(null);
    } on Object {
      return const FailureResult<void, NotificationFailure>(
        NotificationFailure(
          message: 'The reminder could not be cancelled on this device.',
          code: 'notification_cancel_failed',
        ),
      );
    }
  }

  @override
  Future<Result<bool, NotificationFailure>> requestPermission() async {
    try {
      await _ensureInitialized();
      final AndroidFlutterLocalNotificationsPlugin? android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      final IOSFlutterLocalNotificationsPlugin? ios = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      final bool? androidGranted = await android
          ?.requestNotificationsPermission();
      final bool? iosGranted = await ios?.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      return Success<bool, NotificationFailure>(
        androidGranted ?? iosGranted ?? true,
      );
    } on Object {
      return const FailureResult<bool, NotificationFailure>(
        NotificationFailure(
          message: 'Notification permission could not be requested.',
          code: 'notification_permission_failed',
        ),
      );
    }
  }

  @override
  Future<Result<int, NotificationFailure>> scheduledCount() async {
    try {
      await _ensureInitialized();
      final List<PendingNotificationRequest> requests = await _plugin
          .pendingNotificationRequests();
      return Success<int, NotificationFailure>(requests.length);
    } on Object {
      return const FailureResult<int, NotificationFailure>(
        NotificationFailure(
          message: 'Scheduled notifications could not be counted.',
          code: 'notification_count_failed',
        ),
      );
    }
  }

  @override
  Future<Result<void, NotificationFailure>> schedule(
    ExpiryReminder reminder,
  ) async {
    try {
      await _ensureInitialized();
      final timezone.Location location = await _resolveLocation();
      timezone.TZDateTime scheduledAt = timezone.TZDateTime.from(
        reminder.effectiveReminderAt.toLocal(),
        location,
      );
      final timezone.TZDateTime now = timezone.TZDateTime.now(location);
      if (!scheduledAt.isAfter(now)) {
        scheduledAt = now.add(const Duration(minutes: 1));
      }
      await _plugin.zonedSchedule(
        _notificationId(reminder.id),
        'Expiry reminder',
        '${reminder.productName} expires soon.',
        scheduledAt,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId,
            'Expiry reminders',
            channelDescription: 'Warnings for products nearing expiry.',
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: reminder.id,
      );
      return const Success<void, NotificationFailure>(null);
    } on Object {
      return const FailureResult<void, NotificationFailure>(
        NotificationFailure(
          message: 'The expiry reminder could not be scheduled.',
          code: 'notification_schedule_failed',
        ),
      );
    }
  }

  Future<void> _ensureInitialized() async {
    if (_initialized) {
      return;
    }
    timezone_data.initializeTimeZones();
    await _plugin.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
    _initialized = true;
  }

  Future<timezone.Location> _resolveLocation() async {
    try {
      return timezone.getLocation(
        await _timeZoneGateway.getLocalTimeZoneIdentifier(),
      );
    } on Object {
      return timezone.UTC;
    }
  }

  int _notificationId(String reminderId) {
    return reminderId.codeUnits.fold<int>(
      17,
      (int value, int codeUnit) => (value * 31 + codeUnit) & 0x7fffffff,
    );
  }
}
