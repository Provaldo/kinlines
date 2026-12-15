import 'package:kinlines/features/app_lock/domain/lock_settings.dart';

/// App lock storage (F-012, ADR-0020): settings in `app_settings`; the PIN
/// hash and wrong-PIN state in secure storage.
abstract interface class LockRepository {
  Future<LockSettings> settings();
  Future<void> saveSettings(LockSettings settings);

  Future<bool> hasPin();

  /// Stores [pin] as a salted slow hash (BR-LOCK-03).
  Future<void> savePin(String pin);
  Future<bool> checkPin(String pin);
  Future<void> deletePin();

  Future<PinAttempts> attempts();
  Future<void> saveAttempts(PinAttempts attempts);
}
