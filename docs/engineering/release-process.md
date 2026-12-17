# Release process

## Versioning
SemVer `MAJOR.MINOR.PATCH+BUILD`. The build number is set by CI. Conventional Commits drive the CHANGELOG
(release-please or a similar tool, decided by ADR when we reach M9).

## Environments / flavors
See `environments.md`. Only the `prod` flavor goes to the stores.

## Pipelines
| Trigger | GitHub Actions (Linux) | Codemagic (macOS) |
|---|---|---|
| PR | format, analyze, tests, coverage, Android debug build | — |
| merge to `main` | same + Android release build (artifact) | iOS build → TestFlight (internal), optional |
| tag `vX.Y.Z` | Android AAB → Play Console **internal** track | iOS → TestFlight → App Store review (manual promote) |

## Android release signing
Google Play holds the **app signing key** (Play App Signing, on by default for new apps); we sign uploads with our own
**upload key**. A lost upload key can be reset through Play Console support, so it is less critical than the app key,
but it still never goes into git or CI logs.

`android/app/build.gradle.kts` reads the upload key from `apps/flutter/android/key.properties` (git-ignored). Without
that file, release builds are signed with the debug key (fine for `flutter run --release`, rejected by Play).

One-time setup (owner, on this PC):
1. Create the keystore **outside the repo** (asks for a password and your name; use a password manager):
   ```
   mkdir $env:USERPROFILE\.android-keys
   & "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe" -genkeypair -v -storetype PKCS12 -keystore $env:USERPROFILE\.android-keys\kinlines-upload.p12 -alias upload -keyalg RSA -keysize 4096 -validity 10000
   ```
   (PowerShell). With PKCS12 the key password is the store password.
2. Create `apps/flutter/android/key.properties`:
   ```
   storeFile=C:/Users/<you>/.android-keys/kinlines-upload.p12
   storePassword=<password>
   keyAlias=upload
   keyPassword=<password>
   ```
3. Back up the `.p12` file and the password somewhere other than this PC (e.g. the password manager).
4. Build: `flutter build appbundle --flavor prod -t lib/main_prod.dart --release` →
   `build/app/outputs/bundle/prodRelease/app-prod-release.aab`. Check the signer with
   `keytool -printcert -jarfile <aab>` (your name, not "Android Debug").

Uploads to Play are done by hand from this PC for now; a CI upload (keystore as an encrypted secret) can follow.

## iOS on Codemagic
Pipelines live in `/codemagic.yaml` (ADR-0005).

| Workflow | Needs | What it does |
|---|---|---|
| `ios-compile` | a Codemagic account with the repo connected | Unsigned debug build of the dev entry point, **started by hand** (Start new build → `main`) when a change touches native iOS code and before each TestFlight upload. Proves the Swift glue, plugins and the SQLCipher hook compile. First green run: 2026-11-25. Codemagic reports the result to GitHub (GitHub App). |
| `ios-testflight` (to add) | Apple Developer Program + App Store Connect API key in Codemagic, bundle ID decided (environments.md) | Signed build → TestFlight → the owner's iPhone. |

One-time setup (owner): sign up at codemagic.io with GitHub → add the `Provaldo/kinlines` repository (named `circles` until 2026-12-15) (grant the
Codemagic GitHub App access to it) → Codemagic finds `codemagic.yaml` → **Start new build** → workflow
`ios-compile`, branch `main`. Free plan: 500 macOS M2 minutes a month; one compile build takes roughly 10–20.
To let Claude start builds and read logs, create an API token (Codemagic → Teams / User settings →
Integrations → Codemagic API) and give it to the session as the environment variable `CM_API_TOKEN` (never commit it).

## Promotion
Internal (owner) → Closed testing (friends; Google Play requires 12 testers for 14 days for new personal accounts) →
Production with a staged rollout (10% → 50% → 100%).

## Store readiness checklist (M9)
- [x] Privacy policy URL (hosted page) and in-app link: `site/` → https://provaldo.github.io/kinlines/privacy/ (en) and
  `/el/privacy/` (el), published by `.github/workflows/pages.yml`; Settings → Privacy policy (`settings-privacy`)
  opens the page in the app's language in the browser
- [ ] Google Play Data Safety form; Apple privacy "nutrition labels": answers in [store-privacy-answers](store-privacy-answers.md)
- [ ] Permission rationales (contacts, notifications) in-app and in the iOS `Info.plist` strings
- [ ] Screenshots (phone, light/dark), feature graphic, icon, store copy
- [ ] Data export + delete-all-data available
- [ ] Release signing keys stored securely (never in git); Play App Signing enabled (Gradle reads `key.properties`
  since 2026-12-16; the owner creates the upload key, see Android release signing)
- [x] Crash reporting configured (opt-in, no PII): ADR-0028 / F-025, on-device log sent by the user (owner, 2026-12-16)
