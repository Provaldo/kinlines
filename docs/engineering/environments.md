# Environments (flavors)

| Flavor | App ID | Name on device | Purpose |
|---|---|---|---|
| `dev` | `app.kinlines.dev` | Kinlines Dev | Development, seeded fake data, debug tools |
| `prod` | `app.kinlines` (ADR-0026; can never change after the first store release) | Kinlines | Store builds and the owner's real personal data |

- Separate app IDs → both can be installed side by side; **real personal data never lives in the dev app**.
- Fake seed data is generated (never real people).
- The final app ID / bundle ID is decided with the app name before the first store upload (cannot change afterwards).

## Status
- **Android:** flavors `dev` / `prod` in `apps/flutter/android/app/build.gradle.kts`. Run with
  `flutter run --flavor dev -t lib/main_dev.dart`.
- **iOS:** flavors need Xcode schemes and build configurations, which can't be created reliably without a Mac. They are set
  up together with the Codemagic pipeline (ADR-0005). Until then the iOS project has only the default scheme.
