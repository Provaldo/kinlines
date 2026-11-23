# Security & privacy

The app holds sensitive data about the user **and about third parties** who never consented. Treat all of it as sensitive.

## Principles
1. **Data minimization**: collect only what the user enters. No analytics on content.
2. **On-device by default** (ADR-0003). No network calls without an ADR.
3. **Encryption at rest**: SQLCipher DB (ADR-0009), key in Keystore/Keychain. Exports are password-encrypted.
4. **No PII in logs, crash reports, notifications or analytics** (BR-REM-03). Logger has a release-mode filter.
5. **App lock** (F-012): optional biometric/PIN lock; hide content in the app switcher.
6. **Permissions on demand**: request contacts/notifications only when the feature is used, with a rationale screen. The app works fully if they're denied.
7. **User control**: export all data, delete all data, delete individual people permanently.

## Threats considered
| Threat | Mitigation |
|---|---|
| Lost/stolen unlocked phone | App lock, hidden recents preview |
| Device backup extraction | Encrypted DB; key in hardware-backed keystore |
| Over-sharing via notifications | Notifications show the name + event type only |
| Leaks through crash reports | Opt-in, scrubbed, no request bodies |
| Secrets in repo | `.gitignore`, CI secret scanning (gitleaks) before the repo goes public |

## Compliance notes
GDPR: the user is the data controller for their own notes (household exemption for personal use). As the app
publisher we process nothing server-side in v1. Revisit with legal care before adding sync.
