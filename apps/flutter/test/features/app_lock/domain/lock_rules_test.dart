import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/features/app_lock/domain/lock_rules.dart';
import 'package:kinlines/features/app_lock/domain/lock_settings.dart';

void main() {
  final t0 = DateTime.utc(2026, 11, 25, 12);

  group('BR-LOCK-02 shouldLockOnReturn', () {
    test('locks only once the timeout has passed', () {
      const timeout = Duration(minutes: 1);
      expect(
        shouldLockOnReturn(
          leftAt: t0,
          now: t0.add(const Duration(seconds: 59)),
          timeout: timeout,
        ),
        isFalse,
      );
      expect(
        shouldLockOnReturn(
          leftAt: t0,
          now: t0.add(const Duration(seconds: 60)),
          timeout: timeout,
        ),
        isTrue,
      );
    });

    test('Immediately locks on any return', () {
      expect(
        shouldLockOnReturn(leftAt: t0, now: t0, timeout: Duration.zero),
        isTrue,
      );
    });

    test('a clock that went backwards counts as expired', () {
      expect(
        shouldLockOnReturn(
          leftAt: t0,
          now: t0.subtract(const Duration(seconds: 1)),
          timeout: const Duration(hours: 1),
        ),
        isTrue,
      );
    });

    test('default timeout is 1 minute and is one of the choices', () {
      expect(const LockSettings().timeout, const Duration(minutes: 1));
      expect(lockTimeoutChoices, contains(defaultLockTimeout));
    });
  });

  group('BR-LOCK-03 checkNewPin', () {
    test('accepts 4 to 8 digits', () {
      expect(checkNewPin('2580'), isNull);
      expect(checkNewPin('19374628'), isNull);
    });

    test('rejects length and non-digits', () {
      expect(checkNewPin('258'), PinProblem.tooShort);
      expect(checkNewPin('123456789'), PinProblem.tooLong);
      expect(checkNewPin('12a4'), PinProblem.notDigits);
      expect(checkNewPin('12 34'), PinProblem.notDigits);
    });

    test('rejects all-same digits and straight runs', () {
      for (final pin in [
        '1111',
        '00000000',
        '1234',
        '3456789',
        '9876',
        '43210',
      ]) {
        expect(checkNewPin(pin), PinProblem.tooSimple, reason: pin);
      }
    });

    test('allows near-runs and repeats mixed with others', () {
      for (final pin in ['1235', '1122', '8901', '1212']) {
        expect(checkNewPin(pin), isNull, reason: pin);
      }
    });
  });

  group('BR-LOCK-04 waits', () {
    test('no wait for the first 4 wrong PINs', () {
      for (var f = 0; f < 5; f++) {
        expect(waitAfterFailures(f), isNull);
      }
      expect(triesLeftBeforeWait(2), 3);
      expect(triesLeftBeforeWait(7), 0);
    });

    test('30 s after the 5th, doubling, capped at 15 min', () {
      expect(waitAfterFailures(5), const Duration(seconds: 30));
      expect(waitAfterFailures(6), const Duration(minutes: 1));
      expect(waitAfterFailures(7), const Duration(minutes: 2));
      expect(waitAfterFailures(9), const Duration(minutes: 8));
      expect(waitAfterFailures(10), const Duration(minutes: 15));
      expect(waitAfterFailures(1000), const Duration(minutes: 15));
    });

    test('afterWrongPin counts and sets the wait end', () {
      var a = const PinAttempts();
      for (var i = 0; i < 4; i++) {
        a = afterWrongPin(a, t0);
      }
      expect(a, const PinAttempts(failures: 4));
      a = afterWrongPin(a, t0);
      expect(a.failures, 5);
      expect(a.waitUntil, t0.add(const Duration(seconds: 30)));
    });

    test('remainingWait', () {
      final a = PinAttempts(
        failures: 5,
        waitUntil: t0.add(const Duration(seconds: 30)),
      );
      expect(
        remainingWait(a, t0.add(const Duration(seconds: 10))),
        const Duration(seconds: 20),
      );
      expect(remainingWait(a, t0.add(const Duration(seconds: 30))), isNull);
      expect(remainingWait(const PinAttempts(), t0), isNull);
    });
  });
}
