# Security & privacy

The app holds sensitive data about the user **and about third parties** who never consented. Treat all of it as sensitive.

## Principles
1. **Data minimization**: collect only what the user enters. No analytics on content.
2. **On-device by default** (ADR-0003). No network calls without an ADR.
3. **Encryption at rest**: SQLCipher DB (ADR-0009), key in Keystore/Keychain. Backups are SQLCipher files encrypted
   with the user's password (ADR-0021); Circles never sends them anywhere itself.
4. **No PII in logs, crash reports, notifications or analytics** (BR-REM-03). Logger has a release-mode filter.
5. **App lock** (F-012, ADR-0020): optional; biometrics or PIN (user's choice), re-locks after a set time in the
   background (default 1 min); hides content in the app switcher. It's an access gate against someone holding the
   unlocked phone; data at rest is protected by principle 3.
6. **Permissions on demand**: request contacts/notifications only when the feature is used, with a rationale screen. The app works fully if they're denied.
7. **User control**: export all data, delete all data, delete individual people permanently.

## Threats considered
| Threat | Mitigation |
|---|---|
| Lost/stolen unlocked phone | App lock, hidden recents preview |
| Device backup extraction | Encrypted DB; key in hardware-backed keystore |
| Backup file found / leaked | Encrypted with the user's password (SQLCipher KDF); password never stored |
| Wrong backup restored over real data | Merge by default; Replace only after typing a confirmation word (BR-BACKUP-04) |
| PIN guessing | Growing waits after 5 wrong tries, kept across restarts (BR-LOCK-04) |
| Over-sharing via notifications | Notifications show the name + event type only |
| Leaks through crash reports | Opt-in, scrubbed, no request bodies |
| Secrets in repo | `.gitignore`, CI secret scanning (gitleaks) before the repo goes public |

## Compliance notes
GDPR: the user is the data controller for their own notes (household exemption for personal use). As the app
publisher we process nothing server-side in v1. Revisit with legal care before adding sync.
