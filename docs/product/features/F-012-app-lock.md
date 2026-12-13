# F-012 — App lock

- **Status:** Done (2026-11-25)
- **Milestone:** M8
- **Personas:** P1, P2
- **Related:** ADR-0020, ADR-0009 (encrypted DB), BR-LOCK-*, `engineering/security-privacy.md`, F-007 (notifications),
  F-011 (quick actions), F-013 (delete all data), F-015 (incoming files)

## Problem / user story
As someone who writes private notes about the people in my life, I want Kinlines to ask for my fingerprint, face or a
PIN when I open it, so that someone holding my unlocked phone (a partner, a child, a colleague) can't read it.

Owner direction (2026-11-25): the **PIN works on its own** (not only as a fallback); the user **chooses the method**
in Settings; the app **locks again after 1 minute in the background by default**, and that time is a setting.

## Scope
**In:**
- **Settings → Security** (new section):
  - **App lock** on / off.
  - **Unlock with:** *Fingerprint or face* (PIN as the backup) **or** *PIN only*. The first option is shown only
    when the phone has biometrics enrolled; otherwise it's disabled with "Set up fingerprint or face in your phone's
    settings first".
  - **Lock after:** Immediately · 30 seconds · **1 minute (default)** · 5 minutes · 15 minutes · 1 hour.
  - **Change PIN.**
  - **Hide content in recent apps** (on by default once the lock is turned on; can be used without the lock).
- **Turning the lock on:** set a PIN (entered twice) → choose *Unlock with* → done. A PIN is always set, so there is
  always a way in when biometrics fail (wet finger, mask, sensor broken, fingerprints removed).
- **Lock screen:** Kinlines logo and name, nothing personal. With *Fingerprint or face*, the system prompt opens
  automatically; **Use PIN** is always visible. With *PIN only*, a PIN pad.
- **When it locks:** every cold start, and on return after the app was in the background for at least the
  *Lock after* time (BR-LOCK-02).
- **Wrong PIN:** growing wait times after 5 wrong tries (BR-LOCK-04). No data is ever wiped automatically.
- **Forgot PIN:** with *Fingerprint or face*, unlock with biometrics and set a new PIN. Otherwise "Forgot PIN?"
  verifies the phone's own screen lock (PIN / pattern / password) and then asks for a new PIN (BR-LOCK-05,
  owner 2026-11-25). If the phone has no screen lock, the only way out is **Delete all data** (F-013) from the lock
  screen, behind its own confirmation. Until F-013 ships, a dialog explains that reinstalling the app is the only
  way back in.
- **Asks again for sensitive actions** while the lock is on: turning the lock off, changing PIN or method, exporting
  a backup, replacing data from a backup, deleting all data (BR-LOCK-06).
- **Things that open Kinlines while locked** (a reminder notification, an incoming `.vcf`, a backup file) show the
  lock screen first, then continue where they were going.

**Out (later):**
- Separate lock for sensitive facts only (they're already collapsed, F-003).
- Wiping data after N wrong tries (risk of losing everything to a curious child).
- A decoy / duress PIN.
- Encrypting the database key with the PIN (ADR-0020: the lock is an access gate; the data is already encrypted at
  rest by ADR-0009).

## UX
- **Settings → Security** sits between *My cards* and *Phone region*. Its subtitle shows the state: "Off" /
  "Fingerprint or face · after 1 minute" / "PIN · immediately".
- **Set PIN screen:** 4–8 digits, entered twice, "Next" enabled from 4 digits. Rejects all-same digits (`1111`) and
  straight runs (`1234`, `9876`) with "Choose a harder PIN" (BR-LOCK-03).
- **Lock screen:** centered logo, "Kinlines is locked", the fingerprint / face button (re-opens the system prompt)
  and **Use PIN**; PIN pad with large keys, a delete key and dots for entered digits. Wrong PIN → the dots shake,
  "Wrong PIN, 3 tries left before a short wait". During a wait: "Try again in 0:30" and the pad is disabled.
- **Recent apps:** with *Hide content* on, the app switcher shows a plain screen with the Kinlines logo.
- The lock screen respects light/dark, 200% text and TalkBack/VoiceOver (keys are labelled digits; the result of
  each try is announced).

## Data
- `app_settings` keys (no schema change): `app_lock_enabled` (bool), `app_lock_method` (`biometric` | `pin`),
  `app_lock_timeout_seconds` (0 | 30 | 60 | 300 | 900 | 3600; absent = 60), `hide_in_recents` (bool).
- **Secure storage** (Keystore / Keychain, not the DB, not backups): `app_lock_pin` (salted PBKDF2 hash + salt +
  iterations), `app_lock_failed_attempts`, `app_lock_wait_until` (UTC). These survive app restarts so killing the app
  doesn't reset the wait.
- None of these are exported in a backup (BR-BACKUP-05).

## Business rules
BR-LOCK-01 … 07 (Approved).

## Acceptance criteria
- [ ] **AC1** — Given the lock is off, when I turn it on, I set a PIN (twice, matching, not trivial) and choose
  *Unlock with*; the lock is on with *Lock after* = 1 minute. (BR-LOCK-01/03)
- [ ] **AC2** — Given the phone has no biometrics enrolled, *Fingerprint or face* is disabled with an explanation
  and *PIN only* is selected.
- [ ] **AC3** — Given the lock is on, a cold start shows the lock screen before any personal data is built or shown.
- [ ] **AC4** — Given *Lock after* = 1 minute, returning after 59 s doesn't lock and after 60 s does; with
  *Immediately*, any return from the background locks. The biometric prompt itself never counts as leaving.
  (BR-LOCK-02)
- [ ] **AC5** — Given *Fingerprint or face*, the system prompt opens on the lock screen; success unlocks; cancelling
  leaves the lock screen with **Use PIN**.
- [ ] **AC6** — The right PIN unlocks; after 5 wrong tries the pad waits 30 s, then each further wrong try doubles
  the wait up to 15 minutes; the wait survives killing the app; a right PIN resets the count. (BR-LOCK-04)
- [ ] **AC7** — If biometrics stop being available (fingerprints removed), the lock screen falls back to the PIN and
  Settings shows why.
- [ ] **AC8** — Forgot PIN: with biometrics → unlock and set a new PIN; with PIN only → the phone's screen lock, then
  a new PIN; with no phone screen lock → only Delete all data is offered. (BR-LOCK-05)
- [ ] **AC9** — Turning the lock off, changing PIN or method, export, replace and delete all data ask to unlock again
  first. (BR-LOCK-06)
- [ ] **AC10** — With *Hide content in recent apps* on, the app switcher doesn't show Kinlines' content (manual QA:
  Android and iPhone). Screenshots inside the app still work on Android 13+. (BR-LOCK-07)
- [ ] **AC11** — A reminder notification tapped, or a `.vcf` opened, while locked shows the lock screen and then
  goes to the right place.
- [ ] **AC12** — ADR-0013: TalkBack, 200% text, light/dark, Greek, on the lock, set-PIN and Security screens.

## Test plan
- Unit: lock policy (BR-LOCK-02) with an injected clock; PIN rules (BR-LOCK-03); PIN hash and verify; wait times
  (BR-LOCK-04) including restart.
- Widget: acceptance tests with a fake `Authenticator` (biometrics available / not, success / cancel / error) and
  fake secure storage; lifecycle changes driven in the test (`paused` → `resumed`).
- Manual QA: `docs/qa/F-012.md`: real fingerprint on the emulator (`adb emu finger touch 1`) and a real phone; Face
  ID on the iPhone (TestFlight); recent-apps preview on both; notification and `.vcf` while locked.

## Open questions
1. ~~Forgot PIN via the phone's screen lock?~~ Yes: verify with the phone's screen lock, then set a new PIN
   (owner, 2026-11-25).
2. ~~PIN on its own?~~ Yes (owner, 2026-11-25).
3. ~~Lock after?~~ 1 minute default, a setting (owner, 2026-11-25).
