import 'dart:async';

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:kinlines/core/logging/app_logger.dart';
import 'package:kinlines/core/platform/authenticator.dart';
import 'package:kinlines/core/platform/platform_providers.dart';
import 'package:kinlines/core/utils/clock_provider.dart';
import 'package:kinlines/features/app_lock/data/lock_providers.dart';
import 'package:kinlines/features/app_lock/domain/lock_repository.dart';
import 'package:kinlines/features/app_lock/domain/lock_rules.dart';
import 'package:kinlines/features/app_lock/domain/lock_settings.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'app_lock_controller.freezed.dart';
part 'app_lock_controller.g.dart';

enum LockPhase {
  /// Settings not read yet: nothing is shown.
  starting,
  locked,
  unlocked,
}

@freezed
abstract class AppLockState with _$AppLockState {
  const factory({
    @Default(LockPhase.starting) LockPhase phase,
    @Default(LockSettings()) LockSettings settings,
    @Default(PinAttempts()) PinAttempts attempts,
    @Default(false) bool biometricsAvailable,
  }) = _AppLockState;

  const new _();

  /// BR-LOCK-01: biometrics chosen and still usable; otherwise the PIN.
  bool get usesBiometrics =>
      settings.enabled &&
      settings.method == LockMethod.biometric &&
      biometricsAvailable;
}

/// Result of entering a PIN (BR-LOCK-04).
sealed class PinCheck {
  const new();
}

class PinAccepted extends PinCheck {
  const new();
}

class PinWrong extends PinCheck {
  const new({required this.triesLeft, this.wait});

  /// Wrong PINs left before the first wait.
  final int triesLeft;

  /// The wait that starts now, if any.
  final Duration? wait;
}

class PinWaiting extends PinCheck {
  const new(this.left);

  final Duration left;
}

/// The app lock (F-012, ADR-0020): whether the app is locked, its settings,
/// and every way to unlock or change it. The only writer of lock settings.
@Riverpod(keepAlive: true)
class AppLock extends _$AppLock {
  DateTime? _leftAt;
  var _authenticating = false;

  LockRepository get _repo => ref.read(lockRepositoryProvider);
  Authenticator get _auth => ref.read(authenticatorProvider);
  DateTime get _now => ref.read(clockProvider).now();

  @override
  AppLockState build() {
    unawaited(_load());
    return const AppLockState();
  }

  Future<void> _load() async {
    // Never set state while build() is still running.
    await Future<void>.value();
    LockSettings settings;
    try {
      settings = await _repo.settings();
    } on Object catch (e, s) {
      // The database can't be read, so there is nothing to protect.
      AppLogger.error('lock: reading settings failed', error: e, stackTrace: s);
      state = const AppLockState(phase: LockPhase.unlocked);
      return;
    }
    var attempts = const PinAttempts();
    var biometrics = false;
    try {
      if (settings.enabled && !await _repo.hasPin()) {
        // Can't happen through the UI (a PIN is set first); never leave the
        // user locked out without a way in.
        AppLogger.error('lock: enabled without a PIN, turning it off');
        settings = settings.copyWith(enabled: false);
        await _repo.saveSettings(settings);
      }
      attempts = await _repo.attempts();
      biometrics = await _auth.biometricsAvailable();
      await ref
          .read(privacyScreenProvider)
          .setHidden(hidden: settings.hideInRecents);
    } on Object catch (e, s) {
      // Keystore trouble: an enabled lock stays locked (fail closed).
      AppLogger.error('lock: start-up failed', error: e, stackTrace: s);
    }
    state = AppLockState(
      phase: settings.enabled ? LockPhase.locked : LockPhase.unlocked,
      settings: settings,
      attempts: attempts,
      biometricsAvailable: biometrics,
    );
  }

  /// The app went to the background (hidden / paused, not merely inactive).
  void appLeft() {
    if (_authenticating) return;
    _leftAt ??= _now;
  }

  /// The app came back to the foreground (BR-LOCK-02).
  void appReturned() {
    if (_authenticating) return;
    final leftAt = _leftAt;
    _leftAt = null;
    if (leftAt == null) return;
    unawaited(refreshBiometrics());
    final s = state;
    if (s.phase == LockPhase.unlocked &&
        s.settings.enabled &&
        shouldLockOnReturn(
          leftAt: leftAt,
          now: _now,
          timeout: s.settings.timeout,
        )) {
      state = s.copyWith(phase: LockPhase.locked);
    }
  }

  /// AC7: fingerprints may have been removed while away.
  Future<void> refreshBiometrics() async {
    final available = await _auth.biometricsAvailable();
    if (available != state.biometricsAvailable) {
      state = state.copyWith(biometricsAvailable: available);
    }
  }

  /// The system prompt never counts as leaving the app (AC4).
  Future<T> _prompt<T>(Future<T> Function() run) async {
    _authenticating = true;
    try {
      return await run();
    } finally {
      _authenticating = false;
      _leftAt = null;
    }
  }

  /// Fingerprint / face. With [unlock] false it only confirms the user
  /// (BR-LOCK-06).
  Future<AuthOutcome> checkBiometrics(
    String reason, {
    bool unlock = true,
  }) async {
    final outcome = await _prompt(
      () => _auth.authenticate(reason: reason, biometricOnly: true),
    );
    switch (outcome) {
      case AuthOutcome.success:
        await _succeeded(unlock: unlock);
      case AuthOutcome.unavailable:
        state = state.copyWith(biometricsAvailable: false);
      case AuthOutcome.cancelled || AuthOutcome.lockedOut || AuthOutcome.failed:
        break;
    }
    return outcome;
  }

  /// BR-LOCK-04. With [unlock] false it only confirms the user.
  Future<PinCheck> checkPin(String pin, {bool unlock = true}) async {
    final now = _now;
    final waiting = remainingWait(state.attempts, now);
    if (waiting != null) return PinWaiting(waiting);
    if (await _repo.checkPin(pin)) {
      await _succeeded(unlock: unlock);
      return const PinAccepted();
    }
    final attempts = afterWrongPin(state.attempts, now);
    await _repo.saveAttempts(attempts);
    state = state.copyWith(attempts: attempts);
    return PinWrong(
      triesLeft: triesLeftBeforeWait(attempts.failures),
      wait: remainingWait(attempts, now),
    );
  }

  Future<void> _succeeded({required bool unlock}) async {
    if (state.attempts != const PinAttempts()) {
      await _repo.saveAttempts(const PinAttempts());
    }
    state = state.copyWith(
      attempts: const PinAttempts(),
      phase: unlock ? LockPhase.unlocked : state.phase,
    );
  }

  /// "Forgot PIN" (BR-LOCK-05): whether the phone can confirm the user.
  Future<bool> canVerifyWithPhone() async =>
      state.usesBiometrics || await _auth.hasScreenLock();

  /// "Forgot PIN" (BR-LOCK-05): fingerprint / face or the phone's screen
  /// lock. On success the caller asks for a new PIN ([resetPin]).
  Future<AuthOutcome> verifyWithPhone(String reason) =>
      _prompt(() => _auth.authenticate(reason: reason, biometricOnly: false));

  /// BR-LOCK-05: a new PIN after [verifyWithPhone]; unlocks.
  Future<void> resetPin(String pin) async {
    await _repo.savePin(pin);
    await _succeeded(unlock: true);
  }

  /// AC1: turns the lock on with [pin] and [method]; also hides the app in
  /// recent apps (BR-LOCK-07).
  Future<void> enable({required String pin, required LockMethod method}) async {
    await _repo.savePin(pin);
    await _repo.saveAttempts(const PinAttempts());
    await _save(
      state.settings.copyWith(
        enabled: true,
        method: method,
        hideInRecents: true,
      ),
    );
    state = state.copyWith(
      phase: LockPhase.unlocked,
      attempts: const PinAttempts(),
    );
  }

  /// BR-DATA-02: after "delete all data" (whose reset already cleared the
  /// lock settings in `app_settings`): no PIN, no wrong-PIN state, unlocked,
  /// nothing hidden.
  Future<void> forgetAll() async {
    await _repo.deletePin();
    await _repo.saveAttempts(const PinAttempts());
    await ref.read(privacyScreenProvider).setHidden(hidden: false);
    state = state.copyWith(
      phase: LockPhase.unlocked,
      settings: const LockSettings(),
      attempts: const PinAttempts(),
    );
  }

  /// Turns the lock off and forgets the PIN (after confirming, BR-LOCK-06).
  Future<void> disable() async {
    await _repo.deletePin();
    await _repo.saveAttempts(const PinAttempts());
    await _save(state.settings.copyWith(enabled: false));
    state = state.copyWith(
      phase: LockPhase.unlocked,
      attempts: const PinAttempts(),
    );
  }

  Future<void> changePin(String pin) => _repo.savePin(pin);

  Future<void> setMethod(LockMethod method) =>
      _save(state.settings.copyWith(method: method));

  Future<void> setTimeout(Duration timeout) =>
      _save(state.settings.copyWith(timeout: timeout));

  Future<void> setHideInRecents({required bool hidden}) =>
      _save(state.settings.copyWith(hideInRecents: hidden));

  Future<void> _save(LockSettings settings) async {
    await _repo.saveSettings(settings);
    if (settings.hideInRecents != state.settings.hideInRecents) {
      await ref
          .read(privacyScreenProvider)
          .setHidden(hidden: settings.hideInRecents);
    }
    state = state.copyWith(settings: settings);
  }
}
