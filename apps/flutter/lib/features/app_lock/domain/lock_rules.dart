import 'dart:math';

import 'package:kinlines/features/app_lock/domain/lock_settings.dart';

/// BR-LOCK-02: whether the app locks when it comes back to the foreground
/// after leaving at [leftAt]. A clock that went backwards counts as expired.
bool shouldLockOnReturn({
  required DateTime leftAt,
  required DateTime now,
  required Duration timeout,
}) {
  final away = now.difference(leftAt);
  return away.isNegative || away >= timeout;
}

const minPinLength = 4;
const maxPinLength = 8;

enum PinProblem { tooShort, tooLong, notDigits, tooSimple }

/// BR-LOCK-03: why [pin] can't be a new PIN, or null when it can.
PinProblem? checkNewPin(String pin) {
  if (!RegExp(r'^\d*$').hasMatch(pin)) return PinProblem.notDigits;
  if (pin.length < minPinLength) return PinProblem.tooShort;
  if (pin.length > maxPinLength) return PinProblem.tooLong;
  final digits = pin.codeUnits;
  final steps = {
    for (var i = 1; i < digits.length; i++) digits[i] - digits[i - 1],
  };
  // All the same digit (step 0), or a straight run up (+1) or down (-1).
  if (steps.length == 1 && steps.single.abs() <= 1) return PinProblem.tooSimple;
  return null;
}

/// BR-LOCK-04: wrong PINs allowed before the first wait.
const triesBeforeWait = 5;
const firstPinWait = Duration(seconds: 30);
const maxPinWait = Duration(minutes: 15);

/// BR-LOCK-04: the wait after [failures] wrong PINs in a row, or null.
Duration? waitAfterFailures(int failures) {
  if (failures < triesBeforeWait) return null;
  final doublings = min(failures - triesBeforeWait, 10);
  final wait = firstPinWait * pow(2, doublings);
  return wait > maxPinWait ? maxPinWait : wait;
}

/// Wrong PINs left before the first wait (BR-LOCK-04).
int triesLeftBeforeWait(int failures) => max(0, triesBeforeWait - failures);

/// BR-LOCK-04: [attempts] after one more wrong PIN at [now].
PinAttempts afterWrongPin(PinAttempts attempts, DateTime now) {
  final failures = attempts.failures + 1;
  final wait = waitAfterFailures(failures);
  return PinAttempts(
    failures: failures,
    waitUntil: wait == null ? null : now.toUtc().add(wait),
  );
}

/// The time left to wait at [now], or null when a PIN may be tried.
Duration? remainingWait(PinAttempts attempts, DateTime now) {
  final until = attempts.waitUntil;
  if (until == null) return null;
  final left = until.difference(now.toUtc());
  return left > Duration.zero ? left : null;
}
