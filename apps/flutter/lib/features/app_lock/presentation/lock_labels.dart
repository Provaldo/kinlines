import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/features/app_lock/domain/lock_settings.dart';

/// "Immediately", "30 seconds", "1 minute", "1 hour" (F-012).
String lockTimeoutLabel(Duration d, AppLocalizations l10n) {
  if (d == Duration.zero) return l10n.security_timeoutImmediately;
  if (d.inHours >= 1 && d.inMinutes % 60 == 0) {
    return l10n.security_timeoutHours(d.inHours);
  }
  if (d.inMinutes >= 1 && d.inSeconds % 60 == 0) {
    return l10n.security_timeoutMinutes(d.inMinutes);
  }
  return l10n.security_timeoutSeconds(d.inSeconds);
}

String lockMethodLabel(LockMethod m, AppLocalizations l10n) => switch (m) {
  LockMethod.biometric => l10n.security_methodBiometric,
  LockMethod.pin => l10n.security_methodPin,
};

/// Settings row subtitle: "App lock off" / "PIN only · 1 minute".
String securitySummary(
  LockSettings s,
  AppLocalizations l10n, {
  required bool biometricsAvailable,
}) {
  if (!s.enabled) return l10n.settings_securityOff;
  final method = biometricsAvailable ? s.method : LockMethod.pin;
  return l10n.settings_securityOn(
    lockMethodLabel(method, l10n),
    lockTimeoutLabel(s.timeout, l10n),
  );
}
