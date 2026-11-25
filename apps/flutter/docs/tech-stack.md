# Tech stack (package registry)

**Only packages listed here may be used.** To add one: ADR (if it's significant) → add a row → then `pub add`.
Versions are pinned in `pubspec.yaml`; this table records *why*.

| Package | Purpose | ADR | Status |
|---|---|---|---|
| `flutter_riverpod`, `riverpod_annotation`, `riverpod_generator` | State & DI | 0008 | in use |
| `go_router` | Navigation, deep links | — | in use |
| `freezed`, `freezed_annotation`, `json_serializable` | Immutable models | 0007 | planned |
| `drift`, `drift_dev`, `sqlite3` (hook `source: sqlcipher`), `path_provider`, `path` | Encrypted relational DB | 0009 | in use |
| `flutter_secure_storage` | DB key storage | 0009 | in use |
| `material_ui` | Material widgets (split out of the SDK in Flutter 3.47). Never import `package:flutter/material.dart` (ISSUE-004). | — | in use |
| `uuid` | IDs | 0003 | planned |
| `clock` | Testable time | — | in use |
| `intl`, `flutter_localizations` | i18n, date formats. Material strings come from `material_ui`'s `GlobalMaterialLocalizations` (ISSUE-004). | 0014 | in use |
| `flutter_local_notifications`, `timezone`, `flutter_timezone` | Local reminders | 0015 | in use (F-007) |
| `flutter_contacts` | Phone contacts import/link, read-only (source checked: no network code, no runtime dependencies) | 0016 | in use (F-010) |
| `url_launcher` | Call / SMS / email / chat apps (links only; Flutter team package, no network itself) | 0017 | in use (F-011) |
| `qr` | QR code encoding for contact cards (pure Dart; drawn by the design system's `QrCode`). Source checked: no network code | 0019 | in use (F-015) |
| `share_plus` | Share sheet for cards (`.vcf` + text). Source checked: no network code | 0019 | in use (F-015) |
| `mobile_scanner` | Scanning cards (bundled ML Kit / Apple Vision). Its telemetry transport adds INTERNET; the app manifest removes it (ADR-0019 spike; `check_rules` guards it) | 0019 | in use (F-015) |
| `local_auth` | App lock: biometrics and the phone's screen lock (Flutter team). Source to be checked for network code | 0020 | in use (F-012). Source checked: no network code; Android deps are androidx biometric / fragment / core; needs `FlutterFragmentActivity` and an AppCompat launch theme |
| `crypto` | HMAC for the PIN hash (PBKDF2); Dart team, already transitive | 0020 | in use (F-012) |
| `widgetbook` (in `widgetbook/` app only) | Component catalog | 0010 | in use |
| ~~`widgetbook_annotation`, `widgetbook_generator`~~ | Not used: the generator sends usage telemetry (git identity hash, repo URL, use-case names) to Mixpanel at build time (ISSUE-005). Use cases are registered by hand. | 0010 | rejected |
| `very_good_analysis` | Lints | 0012 | in use |
| `riverpod_lint` (analyzer plugin in `analysis_options.yaml`) | Riverpod lints | 0012 | in use |
| `mocktail` | Mocks (platform services) | 0011 | in use |
| `alchemist` | Golden tests | 0011 | in use |
| `fake_async` (dev) | Time-controlled tests (timers, midnight rollover) | 0011 | in use |
| `build_runner` | Code generation | — | in use |

Bundled assets (not packages): **Manrope** font, OFL 1.1, `assets/fonts/manrope/` (license shown on the app's licenses page).
