import 'dart:math';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/core/database/app_database.dart';
import 'package:kinlines/features/app_lock/data/drift_lock_repository.dart';
import 'package:kinlines/features/app_lock/data/pin_hasher.dart';
import 'package:kinlines/features/app_lock/domain/lock_settings.dart';

import '../../../helpers/fake_secret_store.dart';

void main() {
  late AppDatabase db;
  late FakeSecretStore secrets;
  late DriftLockRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    secrets = FakeSecretStore();
    repo = DriftLockRepository(
      db,
      secrets,
      PinHasher(iterations: 5, random: Random(2)),
    );
  });
  tearDown(() => db.close());

  test('defaults: off, PIN, 1 minute, not hidden', () async {
    expect(await repo.settings(), const LockSettings());
  });

  test('saves settings in app_settings', () async {
    const s = LockSettings(
      enabled: true,
      method: LockMethod.biometric,
      timeout: Duration(minutes: 5),
      hideInRecents: true,
    );
    await repo.saveSettings(s);
    expect(await repo.settings(), s);
    final keys = (await db.select(db.appSettings).get()).map((r) => r.key);
    expect(keys, containsAll(DriftLockRepository.settingKeys));
  });

  test('Immediately (0 s) round-trips', () async {
    await repo.saveSettings(const LockSettings(timeout: Duration.zero));
    expect((await repo.settings()).timeout, Duration.zero);
  });

  test('PIN lives only in secure storage, hashed (BR-LOCK-03)', () async {
    expect(await repo.hasPin(), isFalse);
    await repo.savePin('2580');
    expect(await repo.hasPin(), isTrue);
    expect(secrets.values[DriftLockRepository.pinKey], isNot(contains('2580')));
    final dbValues = (await db.select(db.appSettings).get()).map(
      (r) => r.value,
    );
    expect(dbValues.any((v) => v.contains('pbkdf2')), isFalse);
    expect(await repo.checkPin('2580'), isTrue);
    expect(await repo.checkPin('0852'), isFalse);
    await repo.deletePin();
    expect(await repo.checkPin('2580'), isFalse);
  });

  test('wrong-PIN state survives (BR-LOCK-04) and clears', () async {
    final until = DateTime.utc(2026, 11, 25, 12, 0, 30);
    await repo.saveAttempts(PinAttempts(failures: 5, waitUntil: until));
    expect(await repo.attempts(), PinAttempts(failures: 5, waitUntil: until));
    await repo.saveAttempts(const PinAttempts());
    expect(await repo.attempts(), const PinAttempts());
    expect(secrets.values, isEmpty);
  });
}
