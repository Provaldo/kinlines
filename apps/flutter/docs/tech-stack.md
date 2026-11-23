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
| `material_ui` | Material widgets (split out of the SDK in Flutter 3.47) | — | in use |
| `uuid` | IDs | 0003 | planned |
| `clock` | Testable time | — | in use |
| `intl`, `flutter_localizations` | i18n, date formats | — | in use |
| `flutter_local_notifications`, `timezone`, `flutter_timezone` | Local reminders | — | planned (M4) |
| `flutter_contacts` | Phone contacts import/link | — | planned (M6) |
| `url_launcher` | Call/SMS/WhatsApp/email | — | planned (M6) |
| `local_auth` | Biometric app lock | — | planned (M7) |
| `widgetbook`, `widgetbook_annotation`, `widgetbook_generator` | Component catalog | 0010 | planned |
| `very_good_analysis` | Lints | — | in use |
| `mocktail` | Mocks (platform services) | 0011 | in use |
| `alchemist` | Golden tests | 0011 | planned |
| `build_runner` | Code generation | — | in use |
