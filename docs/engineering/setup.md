# Developer setup (Windows)

## Required
| Tool | Why | Check |
|---|---|---|
| Git | version control | `git --version` |
| Flutter SDK (stable) | build/run the app | `flutter doctor -v` |
| Android Studio + Android SDK + an emulator (API 34+) | Android builds/debugging | `flutter doctor` shows ✓ Android toolchain |
| JDK 17+ (bundled with Android Studio) | Gradle | `java -version` |
| VS Code + "Flutter" and "Dart" extensions | editor | — |
| GitHub CLI | repo, PRs | `gh auth status` |
| Maestro CLI (via WSL2 or the Windows install) | E2E tests | `maestro --version` |

## Install Flutter
1. `git clone https://github.com/flutter/flutter.git -b stable C:\Users\<you>\dev\flutter`
2. Add `C:\Users\<you>\dev\flutter\bin` to the user `PATH` and restart the terminal.
3. `flutter doctor --android-licenses`, then `flutter doctor` until Android shows ✓. (The iOS/Xcode items can't be fixed on Windows. That's expected, see ADR-0005.)

## iOS (no Mac)
- Apple Developer Program account (99 USD/yr) → App Store Connect app record.
- Codemagic account linked to GitHub. Signing is configured in Codemagic (automatic code signing via an App Store Connect API key).
- Install TestFlight on the iPhone.

## Run
```
cd apps/flutter
flutter pub get
flutter gen-l10n
dart run build_runner build --delete-conflicting-outputs
flutter run --flavor dev -t lib/main_dev.dart
```
Generated files (`*.g.dart`, `lib/core/l10n/generated/`) are git-ignored, so re-run the two generate steps after
pulling changes that touch providers, drift tables or strings.

The Android NDK version the build asks for is installed with the new Android CLI
(`<sdk>/cmdline-tools/latest/bin/android sdk install "ndk;<version>"`), see ISSUE-002.
Give the emulator at least 4 GB RAM (ISSUE-003).

## Design-system catalog (Widgetbook)
```
cd apps/flutter/widgetbook
flutter run -d chrome      # or -d windows
```
