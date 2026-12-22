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
| `ios-testflight` | Apple Developer Program, the app in App Store Connect, the App Store Connect API key in Codemagic (integration `circles-asc`) | Signed prod build (`lib/main_prod.dart`, bundle ID `app.kinlines`) → TestFlight. Started by hand. Build number = 100 + Codemagic's build counter. |
| `ios-screenshots` | nothing beyond `ios-compile` | Dev debug build on the iPhone Pro simulator (6.3", 1206 × 2622) (`--dart-define=STORE_SCREENSHOTS=true` hides the DEBUG ribbon), Maestro flows in `e2e/maestro/store_screenshots/` → App Store screenshots in English and Greek as artifacts. Started by hand. |

Devices: **iPhone only** (owner, 2026-12-18): `TARGETED_DEVICE_FAMILY = 1` in the Xcode project, no iPad
orientations in `Info.plist`. iPads can still install the app and run it in iPhone mode, and the App Store needs no
iPad screenshots. Native iPad support means setting the family back to `1,2`, checking the layouts on a 13" iPad
and adding iPad screenshots.

One-time setup (owner): sign up at codemagic.io with GitHub → add the `Provaldo/kinlines` repository (named `circles` until 2026-12-15) (grant the
Codemagic GitHub App access to it) → Codemagic finds `codemagic.yaml` → **Start new build** → workflow
`ios-compile`, branch `main`. Free plan: 500 macOS M2 minutes a month; one compile build takes roughly 10–20.
To let Claude start builds and read logs, create an API token (Codemagic → Teams / User settings →
Integrations → Codemagic API) and give it to the session as the environment variable `CM_API_TOKEN` (never commit it).

### TestFlight setup (owner, once)
1. **Apple Developer Program** (developer.apple.com, 99 USD/year). The account used for Waack the World can be reused;
   one account holds many apps. An *individual* account shows the owner's legal name as the seller on the App Store;
   only an *organization* account (needs a D-U-N-S number) can show "Provaldo".
2. **Bundle ID**: Certificates, IDs & Profiles → Identifiers → + → App IDs → App → Explicit `app.kinlines`,
   description "Kinlines". No extra capabilities (local notifications and Face ID need none).
3. **App Store Connect** → Apps → + → New App: iOS, name `Kinlines: Keep in touch`, primary language English (U.S.),
   bundle ID `app.kinlines`, SKU `kinlines`, full access.
4. **API key**: App Store Connect → Users and Access → Integrations → App Store Connect API → Team Keys → +,
   name `Codemagic`, access **App Manager**. Download the `.p8` (only once possible) and note the **Issuer ID** and
   **Key ID**. Keep the `.p8` out of git, next to the Android upload key.
5. **Codemagic** → Team settings → Integrations → Developer Portal → Connect: name **`circles-asc`** (as in
   `codemagic.yaml`), Issuer ID, Key ID, `.p8`.
6. **Codemagic** → Team settings → codemagic.yaml settings → Code signing identities:
   iOS certificates → Generate certificate (Apple Distribution, via `circles-asc`; download and keep its password
   safe), then iOS provisioning profiles → Fetch profiles, or create an App Store profile for `app.kinlines` with that
   certificate in the Apple portal first.
7. Run `ios-testflight` on `main`. After about 10–20 minutes Apple processes the build; it then appears in
   App Store Connect → TestFlight. Add yourself as an internal tester and install with the TestFlight app.

Export compliance: `Info.plist` sets `ITSAppUsesNonExemptEncryption` to `false`, so App Store Connect does not ask
for each build. The answer is "None of the algorithms mentioned above": on iOS, SQLCipher is built against Apple's
CommonCrypto (checked in the built `sqlcipher.framework`: `CCCryptor*`, `CCKeyDerivationPBKDF`), so the app uses only
the operating system's encryption. The PIN is a PBKDF2 hash, the usage reports use HTTPS and an install-key signature
(authentication, not confidentiality), and secrets live in the Keychain. No French declaration is needed. Recheck this
if the app adds its own encryption code (for example, encrypted backup files) or a SQLCipher build with OpenSSL.

## Promotion
Internal (owner) → Closed testing (friends; Google Play requires 12 testers for 14 days for new personal accounts) →
Production with a staged rollout (10% → 50% → 100%).

## Store readiness checklist (M9)
- [x] Privacy policy URL (hosted page) and in-app link: `site/` → https://provaldo.github.io/kinlines/privacy/ (en) and
  `/el/privacy/` (el), published by `.github/workflows/pages.yml`; Settings → Privacy policy (`settings-privacy`)
  opens the page in the app's language in the browser
- [ ] Google Play Data Safety form; Apple privacy "nutrition labels": answers in [store-privacy-answers](store-privacy-answers.md)
- [ ] Permission rationales (contacts, notifications) in-app and in the iOS `Info.plist` strings (iOS strings in en
  and el via `InfoPlist.strings`, 2026-12-17)
- [ ] Screenshots (phone, light/dark), feature graphic, icon, store copy
- [ ] Data export + delete-all-data available
- [ ] Release signing keys stored securely (never in git); Play App Signing enabled (Gradle reads `key.properties`
  since 2026-12-16; the owner creates the upload key, see Android release signing)
- [x] Crash reporting configured (opt-in, no PII): ADR-0028 / F-025, on-device log sent by the user (owner, 2026-12-16)
