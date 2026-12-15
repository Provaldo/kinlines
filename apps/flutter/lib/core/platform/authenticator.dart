import 'package:kinlines/core/logging/app_logger.dart';
import 'package:local_auth/local_auth.dart';

/// Result of a system authentication prompt.
enum AuthOutcome {
  success,

  /// The user closed the prompt (or the system did, e.g. the app left).
  cancelled,

  /// Biometrics / a screen lock aren't set up on this phone.
  unavailable,

  /// Too many tries; the phone's own lockout applies.
  lockedOut,
  failed,
}

/// The phone's own authentication (ADR-0020): fingerprint / face, or its
/// screen lock. Overridden in tests with a fake.
abstract interface class Authenticator {
  /// Fingerprint or face is enrolled and usable by the app.
  Future<bool> biometricsAvailable();

  /// The phone has a screen lock (PIN / pattern / password) or biometrics.
  Future<bool> hasScreenLock();

  /// Shows the system prompt. With [biometricOnly] false the phone's screen
  /// lock is accepted too (BR-LOCK-05 "Forgot PIN").
  Future<AuthOutcome> authenticate({
    required String reason,
    required bool biometricOnly,
  });
}

class LocalAuthAuthenticator implements Authenticator {
  new([LocalAuthentication? auth]) : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  @override
  Future<bool> biometricsAvailable() async {
    try {
      return await _auth.canCheckBiometrics &&
          (await _auth.getAvailableBiometrics()).isNotEmpty;
    } on Exception catch (e) {
      AppLogger.error('auth: biometrics check failed', error: e);
      return false;
    }
  }

  @override
  Future<bool> hasScreenLock() async {
    try {
      return await _auth.isDeviceSupported();
    } on Exception catch (e) {
      AppLogger.error('auth: screen lock check failed', error: e);
      return false;
    }
  }

  @override
  Future<AuthOutcome> authenticate({
    required String reason,
    required bool biometricOnly,
  }) async {
    try {
      final ok = await _auth.authenticate(
        localizedReason: reason,
        biometricOnly: biometricOnly,
        // No extra "Confirm" tap after face unlock.
        sensitiveTransaction: false,
      );
      return ok ? AuthOutcome.success : AuthOutcome.failed;
    } on LocalAuthException catch (e) {
      return switch (e.code) {
        LocalAuthExceptionCode.userCanceled ||
        LocalAuthExceptionCode.systemCanceled ||
        LocalAuthExceptionCode.timeout ||
        LocalAuthExceptionCode.userRequestedFallback => AuthOutcome.cancelled,
        LocalAuthExceptionCode.noCredentialsSet ||
        LocalAuthExceptionCode.noBiometricsEnrolled ||
        LocalAuthExceptionCode.noBiometricHardware ||
        LocalAuthExceptionCode.biometricHardwareTemporarilyUnavailable =>
          AuthOutcome.unavailable,
        LocalAuthExceptionCode.temporaryLockout ||
        LocalAuthExceptionCode.biometricLockout => AuthOutcome.lockedOut,
        _ => _failed(e),
      };
    } on Exception catch (e) {
      return _failed(e);
    }
  }

  AuthOutcome _failed(Object e) {
    AppLogger.error('auth: prompt failed', error: e);
    return AuthOutcome.failed;
  }
}
