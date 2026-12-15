import 'dart:async';
import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:kinlines/core/logging/app_logger.dart';
import 'package:kinlines/core/notifications/notification_service.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// [NotificationService] on `flutter_local_notifications` (ADR-0015).
///
/// - Time zones come from the bundled `timezone` data (no network).
/// - Inexact scheduling: no exact-alarm permission.
/// - Lock screen: `visibility: private` hides the text when locked.
class LocalNotificationService implements NotificationService {
  final _plugin = FlutterLocalNotificationsPlugin();
  final _taps = StreamController<String>.broadcast();

  static const _channelId = 'reminders';
  static const _groupKey = 'app.kinlines.reminders';

  /// Call once before `runApp`. [channelName] / [channelDescription] are the
  /// localized names Android shows in system settings.
  Future<void> init({
    required String channelName,
    required String channelDescription,
  }) async {
    tz_data.initializeTimeZones();
    try {
      final zone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(zone.identifier));
    } on Object catch (e) {
      // Falls back to UTC; reminders would be off by the UTC offset, so log.
      AppLogger.error('notifications: time zone lookup failed', error: e);
    }
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        // Permission is asked in context, never at startup (ADR-0015).
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestSoundPermission: false,
          requestBadgePermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (r) {
        if (r.payload case final String id) _taps.add(id);
      },
    );
    _details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        channelName,
        channelDescription: channelDescription,
        visibility: NotificationVisibility.private,
        groupKey: _groupKey,
        category: AndroidNotificationCategory.reminder,
      ),
      iOS: const DarwinNotificationDetails(threadIdentifier: _groupKey),
    );
  }

  late NotificationDetails _details;

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  IOSFlutterLocalNotificationsPlugin? get _ios => _plugin
      .resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin
      >();

  @override
  Stream<String> get taps => _taps.stream;

  @override
  Future<String?> launchPayload() async {
    final details = await _plugin.getNotificationAppLaunchDetails();
    if (!(details?.didNotificationLaunchApp ?? false)) return null;
    return details?.notificationResponse?.payload;
  }

  @override
  Future<bool> isPermitted() async {
    if (Platform.isAndroid) {
      return await _android?.areNotificationsEnabled() ?? false;
    }
    final perms = await _ios?.checkPermissions();
    return perms?.isEnabled ?? false;
  }

  @override
  Future<bool> requestPermission() async {
    if (Platform.isAndroid) {
      return await _android?.requestNotificationsPermission() ?? false;
    }
    return await _ios?.requestPermissions(alert: true, sound: true) ?? false;
  }

  @override
  Future<void> replaceAll(List<ScheduledNotification> notifications) async {
    await _plugin.cancelAll();
    for (final n in notifications) {
      await _plugin.zonedSchedule(
        id: n.id,
        scheduledDate: tz.TZDateTime(
          tz.local,
          n.when.year,
          n.when.month,
          n.when.day,
          n.when.hour,
          n.when.minute,
        ),
        notificationDetails: _details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        title: n.title,
        payload: n.payload,
      );
    }
    AppLogger.info('notifications: scheduled ${notifications.length}');
  }
}
