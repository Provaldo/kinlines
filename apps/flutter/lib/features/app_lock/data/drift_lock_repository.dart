import 'package:kinlines/core/database/app_database.dart';
import 'package:kinlines/core/platform/secret_store.dart';
import 'package:kinlines/features/app_lock/data/pin_hasher.dart';
import 'package:kinlines/features/app_lock/domain/lock_repository.dart';
import 'package:kinlines/features/app_lock/domain/lock_settings.dart';

/// [LockRepository] on `app_settings` + [SecretStore] (ADR-0020).
class DriftLockRepository implements LockRepository {
  new(this._db, this._secrets, this._hasher);

  final AppDatabase _db;
  final SecretStore _secrets;
  final PinHasher _hasher;

  static const _enabled = 'app_lock_enabled';
  static const _method = 'app_lock_method';
  static const _timeout = 'app_lock_timeout_seconds';
  static const _hide = 'hide_in_recents';
  static const List<String> settingKeys = [_enabled, _method, _timeout, _hide];

  static const pinKey = 'circles.lock.pin.v1';
  static const failuresKey = 'circles.lock.failures';
  static const waitUntilKey = 'circles.lock.wait_until';

  @override
  Future<LockSettings> settings() async {
    final rows = await (_db.select(
      _db.appSettings,
    )..where((s) => s.key.isIn(settingKeys))).get();
    final map = {for (final r in rows) r.key: r.value};
    final seconds = int.tryParse(map[_timeout] ?? '');
    return LockSettings(
      enabled: map[_enabled] == 'true',
      method: map[_method] == LockMethod.biometric.name
          ? LockMethod.biometric
          : LockMethod.pin,
      timeout: seconds == null || seconds < 0
          ? defaultLockTimeout
          : Duration(seconds: seconds),
      hideInRecents: map[_hide] == 'true',
    );
  }

  @override
  Future<void> saveSettings(LockSettings s) => _db.batch((b) {
    b.insertAllOnConflictUpdate(_db.appSettings, [
      AppSettingsCompanion.insert(key: _enabled, value: '${s.enabled}'),
      AppSettingsCompanion.insert(key: _method, value: s.method.name),
      AppSettingsCompanion.insert(
        key: _timeout,
        value: '${s.timeout.inSeconds}',
      ),
      AppSettingsCompanion.insert(key: _hide, value: '${s.hideInRecents}'),
    ]);
  });

  @override
  Future<bool> hasPin() async => (await _secrets.read(pinKey)) != null;

  @override
  Future<void> savePin(String pin) async {
    await _secrets.write(pinKey, await _hasher.hash(pin));
  }

  @override
  Future<bool> checkPin(String pin) async {
    final stored = await _secrets.read(pinKey);
    return stored != null && await _hasher.verify(pin, stored);
  }

  @override
  Future<void> deletePin() => _secrets.delete(pinKey);

  @override
  Future<PinAttempts> attempts() async => PinAttempts(
    failures: int.tryParse(await _secrets.read(failuresKey) ?? '') ?? 0,
    waitUntil: DateTime.tryParse(await _secrets.read(waitUntilKey) ?? ''),
  );

  @override
  Future<void> saveAttempts(PinAttempts a) async {
    if (a.failures == 0) {
      await _secrets.delete(failuresKey);
    } else {
      await _secrets.write(failuresKey, '${a.failures}');
    }
    final until = a.waitUntil;
    if (until == null) {
      await _secrets.delete(waitUntilKey);
    } else {
      await _secrets.write(waitUntilKey, until.toUtc().toIso8601String());
    }
  }
}
