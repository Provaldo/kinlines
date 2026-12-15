import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:kinlines/core/platform/authenticator.dart';
import 'package:kinlines/core/platform/platform_providers.dart';
import 'package:kinlines/core/platform/privacy_screen.dart';
import 'package:kinlines/features/app_lock/data/lock_providers.dart';
import 'package:kinlines/features/app_lock/domain/lock_repository.dart';
import 'package:kinlines/features/app_lock/domain/lock_settings.dart';

/// In-memory [LockRepository] (PIN kept in plain text: tests only).
class FakeLockRepository implements LockRepository {
  new({
    this.stored = const LockSettings(),
    this.pin,
    this.saved = const PinAttempts(),
  });

  /// A repository with the lock on and [pin] set.
  factory locked({
    String pin = '2580',
    LockMethod method = LockMethod.pin,
    Duration timeout = defaultLockTimeout,
  }) => FakeLockRepository(
    stored: LockSettings(
      enabled: true,
      method: method,
      timeout: timeout,
      hideInRecents: true,
    ),
    pin: pin,
  );

  LockSettings stored;
  String? pin;
  PinAttempts saved;

  @override
  Future<LockSettings> settings() async => stored;

  @override
  Future<void> saveSettings(LockSettings settings) async => stored = settings;

  @override
  Future<bool> hasPin() async => pin != null;

  @override
  Future<void> savePin(String pin) async => this.pin = pin;

  @override
  Future<bool> checkPin(String pin) async => pin == this.pin;

  @override
  Future<void> deletePin() async => pin = null;

  /// Simulates a keystore failure on start-up.
  bool failAttempts = false;

  @override
  Future<PinAttempts> attempts() async {
    if (failAttempts) throw StateError('keystore');
    return saved;
  }

  @override
  Future<void> saveAttempts(PinAttempts attempts) async => saved = attempts;
}

class FakeAuthenticator implements Authenticator {
  new({
    this.biometrics = false,
    this.screenLock = true,
    this.outcome = AuthOutcome.success,
  });

  bool biometrics;
  bool screenLock;

  /// What the next prompts return.
  AuthOutcome outcome;

  /// `biometricOnly` of each prompt shown.
  final prompts = <bool>[];

  /// Called while a prompt is "open" (e.g. to send lifecycle events).
  void Function()? whilePrompting;

  @override
  Future<bool> biometricsAvailable() async => biometrics;

  @override
  Future<bool> hasScreenLock() async => screenLock;

  @override
  Future<AuthOutcome> authenticate({
    required String reason,
    required bool biometricOnly,
  }) async {
    prompts.add(biometricOnly);
    whilePrompting?.call();
    return outcome;
  }
}

class FakePrivacyScreen implements PrivacyScreen {
  bool? hidden;

  @override
  Future<void> setHidden({required bool hidden}) async => this.hidden = hidden;
}

/// Overrides for the app lock; lock off unless [repository] says otherwise.
List<Override> appLockOverrides({
  FakeLockRepository? repository,
  FakeAuthenticator? authenticator,
  FakePrivacyScreen? privacy,
}) => [
  lockRepositoryProvider.overrideWithValue(repository ?? FakeLockRepository()),
  authenticatorProvider.overrideWithValue(authenticator ?? FakeAuthenticator()),
  privacyScreenProvider.overrideWithValue(privacy ?? FakePrivacyScreen()),
];
