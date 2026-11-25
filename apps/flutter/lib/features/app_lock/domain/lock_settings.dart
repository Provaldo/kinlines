import 'package:freezed_annotation/freezed_annotation.dart';

part 'lock_settings.freezed.dart';

/// How the app is unlocked (F-012, BR-LOCK-01). A PIN is always set; with
/// [biometric] it is the backup.
enum LockMethod { biometric, pin }

/// Default "Lock after" (owner, 2026-11-25).
const defaultLockTimeout = Duration(minutes: 1);

/// The "Lock after" choices (BR-LOCK-02).
const List<Duration> lockTimeoutChoices = [
  Duration.zero,
  Duration(seconds: 30),
  Duration(minutes: 1),
  Duration(minutes: 5),
  Duration(minutes: 15),
  Duration(hours: 1),
];

/// Settings → Security (F-012).
@freezed
abstract class LockSettings with _$LockSettings {
  const factory({
    @Default(false) bool enabled,
    @Default(LockMethod.pin) LockMethod method,
    @Default(defaultLockTimeout) Duration timeout,

    /// BR-LOCK-07.
    @Default(false) bool hideInRecents,
  }) = _LockSettings;
}

/// Wrong-PIN state (BR-LOCK-04), kept across restarts.
@freezed
abstract class PinAttempts with _$PinAttempts {
  const factory({
    /// Wrong PINs in a row.
    @Default(0) int failures,

    /// No PIN is checked before this time (UTC).
    DateTime? waitUntil,
  }) = _PinAttempts;
}
