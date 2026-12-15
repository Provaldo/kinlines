import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/core/platform/authenticator.dart';
import 'package:kinlines/core/utils/clock_provider.dart';
import 'package:kinlines/features/app_lock/domain/lock_settings.dart';
import 'package:kinlines/features/app_lock/presentation/app_lock_controller.dart';

import '../../../helpers/fake_app_lock.dart';

void main() {
  late DateTime now;
  late FakeLockRepository repo;
  late FakeAuthenticator auth;
  late FakePrivacyScreen privacy;

  setUp(() {
    now = DateTime.utc(2026, 11, 25, 12);
    repo = FakeLockRepository();
    auth = FakeAuthenticator();
    privacy = FakePrivacyScreen();
  });

  Future<ProviderContainer> start() async {
    final c = ProviderContainer(
      overrides: [
        ...appLockOverrides(
          repository: repo,
          authenticator: auth,
          privacy: privacy,
        ),
        clockProvider.overrideWithValue(Clock(() => now)),
      ],
    );
    addTearDown(c.dispose);
    expect(c.read(appLockProvider).phase, LockPhase.starting);
    await pumpEventQueue();
    return c;
  }

  AppLock ctrl(ProviderContainer c) => c.read(appLockProvider.notifier);
  LockPhase phase(ProviderContainer c) => c.read(appLockProvider).phase;

  void away(ProviderContainer c, Duration d) {
    ctrl(c).appLeft();
    now = now.add(d);
    ctrl(c).appReturned();
  }

  test('lock off: starts unlocked and never locks', () async {
    final c = await start();
    expect(phase(c), LockPhase.unlocked);
    away(c, const Duration(hours: 5));
    expect(phase(c), LockPhase.unlocked);
    expect(privacy.hidden, isFalse);
  });

  test('AC3: lock on: a cold start is locked', () async {
    repo = FakeLockRepository.locked();
    final c = await start();
    expect(phase(c), LockPhase.locked);
    expect(privacy.hidden, isTrue);
  });

  test('AC4 / BR-LOCK-02: locks after 1 minute away, not before', () async {
    repo = FakeLockRepository.locked();
    final c = await start();
    await ctrl(c).checkPin('2580');
    expect(phase(c), LockPhase.unlocked);

    away(c, const Duration(seconds: 59));
    expect(phase(c), LockPhase.unlocked);
    away(c, const Duration(seconds: 60));
    expect(phase(c), LockPhase.locked);
  });

  test('AC4: Immediately locks on any return', () async {
    repo = FakeLockRepository.locked(timeout: Duration.zero);
    final c = await start();
    await ctrl(c).checkPin('2580');
    away(c, Duration.zero);
    expect(phase(c), LockPhase.locked);
  });

  test('AC4: the system prompt never counts as leaving', () async {
    repo = FakeLockRepository.locked(
      method: LockMethod.biometric,
      timeout: Duration.zero,
    );
    auth.biometrics = true;
    final c = await start();
    auth.whilePrompting = () => ctrl(c).appLeft();
    expect(await ctrl(c).checkBiometrics('why'), AuthOutcome.success);
    ctrl(c).appReturned();
    expect(phase(c), LockPhase.unlocked);
    expect(auth.prompts, [true]);
  });

  test('AC5: cancelling biometrics stays locked', () async {
    repo = FakeLockRepository.locked(method: LockMethod.biometric);
    auth
      ..biometrics = true
      ..outcome = AuthOutcome.cancelled;
    final c = await start();
    expect(c.read(appLockProvider).usesBiometrics, isTrue);
    await ctrl(c).checkBiometrics('why');
    expect(phase(c), LockPhase.locked);
  });

  test('AC7: biometrics gone falls back to the PIN', () async {
    repo = FakeLockRepository.locked(method: LockMethod.biometric);
    auth.biometrics = true;
    final c = await start();
    auth
      ..biometrics = false
      ..outcome = AuthOutcome.unavailable;
    await ctrl(c).checkBiometrics('why');
    expect(c.read(appLockProvider).usesBiometrics, isFalse);
    expect(c.read(appLockProvider).settings.method, LockMethod.biometric);
  });

  group('AC6 / BR-LOCK-04 wrong PINs', () {
    test('counts down, then waits 30 s, doubling', () async {
      repo = FakeLockRepository.locked();
      final c = await start();
      for (var left = 4; left >= 1; left--) {
        final r = await ctrl(c).checkPin('0000') as PinWrong;
        expect(r.triesLeft, left);
        expect(r.wait, isNull);
      }
      final fifth = await ctrl(c).checkPin('0000') as PinWrong;
      expect(fifth.wait, const Duration(seconds: 30));

      // Even the right PIN isn't checked during the wait.
      final waiting = await ctrl(c).checkPin('2580');
      expect(waiting, isA<PinWaiting>());
      expect(phase(c), LockPhase.locked);

      now = now.add(const Duration(seconds: 30));
      final sixth = await ctrl(c).checkPin('0000') as PinWrong;
      expect(sixth.wait, const Duration(minutes: 1));
    });

    test('the wait survives a restart', () async {
      repo = FakeLockRepository.locked();
      var c = await start();
      for (var i = 0; i < 5; i++) {
        await ctrl(c).checkPin('0000');
      }
      c.dispose();
      c = await start();
      expect(c.read(appLockProvider).attempts.failures, 5);
      expect(await ctrl(c).checkPin('2580'), isA<PinWaiting>());
    });

    test('the right PIN resets the count', () async {
      repo = FakeLockRepository.locked();
      final c = await start();
      await ctrl(c).checkPin('0000');
      await ctrl(c).checkPin('0000');
      expect(await ctrl(c).checkPin('2580'), isA<PinAccepted>());
      expect(repo.saved.failures, 0);
      expect(c.read(appLockProvider).attempts.failures, 0);
    });
  });

  test('BR-LOCK-06: confirming does not change the phase', () async {
    repo = FakeLockRepository.locked();
    final c = await start();
    await ctrl(c).checkPin('2580');
    expect(await ctrl(c).checkPin('2580', unlock: false), isA<PinAccepted>());
    expect(phase(c), LockPhase.unlocked);
  });

  group('AC8 / BR-LOCK-05 forgot PIN', () {
    test('phone screen lock, then a new PIN unlocks', () async {
      repo = FakeLockRepository.locked();
      final c = await start();
      expect(await ctrl(c).canVerifyWithPhone(), isTrue);
      expect(await ctrl(c).verifyWithPhone('why'), AuthOutcome.success);
      expect(auth.prompts, [false]);
      await ctrl(c).resetPin('1357');
      expect(phase(c), LockPhase.unlocked);
      expect(repo.pin, '1357');
    });

    test('no screen lock and no biometrics: no way to verify', () async {
      repo = FakeLockRepository.locked();
      auth.screenLock = false;
      final c = await start();
      expect(await ctrl(c).canVerifyWithPhone(), isFalse);
    });
  });

  group('settings', () {
    test('AC1: enable sets the PIN, method, 1 minute and hiding', () async {
      final c = await start();
      await ctrl(c).enable(pin: '2580', method: LockMethod.biometric);
      expect(repo.pin, '2580');
      expect(
        repo.stored,
        const LockSettings(
          enabled: true,
          method: LockMethod.biometric,
          hideInRecents: true,
        ),
      );
      expect(privacy.hidden, isTrue);
      expect(phase(c), LockPhase.unlocked);
    });

    test('disable forgets the PIN', () async {
      repo = FakeLockRepository.locked();
      final c = await start();
      await ctrl(c).checkPin('2580');
      await ctrl(c).disable();
      expect(repo.pin, isNull);
      expect(repo.stored.enabled, isFalse);
      away(c, const Duration(hours: 1));
      expect(phase(c), LockPhase.unlocked);
    });

    test('timeout, method, hiding and PIN changes are saved', () async {
      repo = FakeLockRepository.locked();
      final c = await start();
      await ctrl(c).setTimeout(const Duration(minutes: 5));
      await ctrl(c).setMethod(LockMethod.biometric);
      await ctrl(c).setHideInRecents(hidden: false);
      await ctrl(c).changePin('1357');
      expect(repo.stored.timeout, const Duration(minutes: 5));
      expect(repo.stored.method, LockMethod.biometric);
      expect(privacy.hidden, isFalse);
      expect(repo.pin, '1357');
    });

    test('a keystore failure keeps an enabled lock locked', () async {
      repo = FakeLockRepository.locked()..failAttempts = true;
      final c = await start();
      expect(phase(c), LockPhase.locked);
    });

    test('enabled without a PIN is treated as off', () async {
      repo = FakeLockRepository(stored: const LockSettings(enabled: true));
      final c = await start();
      expect(phase(c), LockPhase.unlocked);
      expect(repo.stored.enabled, isFalse);
    });
  });
}
