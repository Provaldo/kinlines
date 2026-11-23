import 'package:freezed_annotation/freezed_annotation.dart';

part 'notification_service.freezed.dart';

/// One notification to schedule (ADR-0015). Text is already localized and
/// contains only a display name + event type (BR-REM-03).
@freezed
abstract class ScheduledNotification with _$ScheduledNotification {
  const factory({
    required int id,

    /// Local wall-clock time.
    required DateTime when,
    required String title,

    /// The person id, opened when the notification is tapped.
    required String payload,
  }) = _ScheduledNotification;
}

/// Platform notifications behind an interface (architecture.md: platform
/// code is isolated and faked in tests).
abstract interface class NotificationService {
  /// Person ids of tapped notifications while the app runs.
  Stream<String> get taps;

  /// The person id of the notification that launched the app, if any.
  Future<String?> launchPayload();

  Future<bool> isPermitted();

  /// Shows the OS permission dialog (Android 13+, iOS). Returns the result.
  Future<bool> requestPermission();

  /// Replaces every scheduled notification with [notifications] (the
  /// scheduler reconciles, BR-REM-05).
  Future<void> replaceAll(List<ScheduledNotification> notifications);
}
