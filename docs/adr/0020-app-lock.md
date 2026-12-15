# ADR-0020 — App lock: biometrics, PIN and hiding from recent apps

- **Status:** Accepted
- **Date:** 2026-11-25
- **Deciders:** Owner
- **Scope:** Product + Flutter

## Context
F-012 adds an optional lock: fingerprint / face or a PIN the user chooses, re-locking after a set time in the
background, and content hidden in the app switcher. The data is already encrypted at rest (ADR-0009: SQLCipher,
random key in Keystore / Keychain). The threat is a person **holding the unlocked phone**, not a forensic attacker.
The release app has no INTERNET permission (ADR-0019) and every package's source is checked for network code.

## Options considered
**Biometrics**
1. **`local_auth`** (Flutter team): fingerprint / face / iris through Android BiometricPrompt and iOS
   LocalAuthentication; can also verify the phone's own screen lock (device credential). No network code. Needs
   `MainActivity` to extend `FlutterFragmentActivity` and `NSFaceIDUsageDescription` on iOS.
2. Own platform channel to BiometricPrompt / LAContext: more native code, two platforms to maintain. Rejected.

**PIN storage**
1. **Salted PBKDF2-HMAC-SHA256 hash in `flutter_secure_storage`** (already used for the DB key), using the Dart
   team's `crypto` package (HMAC; already in the lock file through other packages). The wrong-try counter and wait
   end time live there too, so a restart doesn't reset them.
2. Store the PIN hash in the database: it would be copied into backups (F-013) and reset by Replace. Rejected.
3. **Wrap the DB key with the PIN** (the PIN decrypts the database): strongest, but then biometrics need a second
   Keystore-bound key, "Forgot PIN" means losing all data, and every lock / unlock closes and reopens the database.
   Too much risk and complexity for the threat above. Rejected for v1; possible later.

A 4–8 digit PIN has at most 10⁸ values, so hashing alone doesn't stop an offline attacker who already has the
Keystore contents; it keeps the PIN out of plain sight. The real protection is the Keystore plus the growing wait
times (BR-LOCK-04).

**Hiding content in recent apps**
1. Android `FLAG_SECURE`: hides the preview but also blocks screenshots and screen recording of the whole app.
2. **Android 13+ `Activity.setRecentsScreenshotEnabled(false)`**: hides only the preview; `FLAG_SECURE` only on
   Android 12 and older. iOS: an opaque cover view with the logo added in `sceneWillResignActive` (native, so it's in
   place before iOS takes the snapshot; a Flutter overlay may be drawn too late).
3. A Flutter overlay on `AppLifecycleState.inactive` only: unreliable timing on both platforms. Rejected.

**Lock timing**
- Lock state is a Riverpod notifier above the router. It records the time on `AppLifecycleState.paused` / `hidden`
  (not `inactive`, which also fires for the system biometric prompt, the notification shade and permission
  dialogs) and compares on `resumed` using the injected `clock`. A cold start always locks.

## Decision
- **`local_auth`** for biometrics and for verifying the phone's screen lock ("Forgot PIN", owner 2026-11-25). Source to be checked for network code before it's marked *in use*.
- **PIN** as a salted PBKDF2-HMAC-SHA256 hash (random 16-byte salt, iteration count stored with the hash, tuned to
  ~250 ms on the Pixel 8 emulator) in `flutter_secure_storage`, using **`crypto`** as a direct dependency.
- **Recent apps:** option 2, through the existing `app.kinlines/device` channel (`setHideInRecents(bool)`) and the
  iOS scene delegate.
- Behind interfaces in `core/platform`: `Authenticator` (biometrics available? authenticate, device credential) and
  `PrivacyScreen` (hide in recents), faked in tests. The lock gate sits above the router so nothing personal is built
  while locked; deep links and incoming files wait behind it.
- Lock settings in `app_settings`; PIN hash and counters in secure storage only (never in backups).

## Device check (2026-11-25)
On Android 17 `setRecentsScreenshotEnabled(false)` blanks the saved snapshot, which is what someone sees in recents
after the app was left. Opening recents straight from inside Circles still animates the live window (the owner is
looking at it anyway). Accepted; `FLAG_SECURE` would close that gap but blocks screenshots everywhere in the app.

## Consequences
- Positive: two small, maintained packages (one already transitive); no new permissions beyond
  `USE_BIOMETRIC` (Android, added by `local_auth`) and the Face ID usage string (iOS).
- Negative / trade-offs: on Android 12 and older, hiding from recents also blocks screenshots. The lock doesn't
  protect against someone who can extract the Keystore (accepted; ADR-0009 covers data at rest).
- Follow-ups: `MainActivity` → `FlutterFragmentActivity` (check F-015 incoming-file glue still works);
  `tech-stack.md` rows for `local_auth` and `crypto`; Face ID string in iOS `Info.plist` (Codemagic build);
  `engineering/security-privacy.md` updated.
