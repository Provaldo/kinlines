# ISSUE-006 — flutter_local_notifications needs compileSdk 37

- **Date:** 2026-11-23
- **Area:** android
- **Status:** Resolved

## Symptom
`flutter build apk` failed in `:app:checkDevDebugAarMetadata`: "Dependency ':flutter_local_notifications' requires
libraries and applications that depend on it to compile against version 37 or later of the Android APIs. :app is
currently compiled against android-36." (also `androidx.core:core(-ktx):1.19.0`). `flutter test` and `flutter analyze`
were green, so only a device build shows it.

## Root cause
flutter_local_notifications 23 pulls androidx.core 1.19, which requires compileSdk 37; Flutter 3.50's default
`flutter.compileSdkVersion` is 36.

## Fix
`compileSdk = 37` in `android/app/build.gradle.kts` (SDK platform `android-37.0` installed). Only the compile SDK:
`targetSdk` (runtime behavior) stays at the Flutter default. Also added core library desugaring, required by the plugin.

## Prevention
CI builds the Android APK, so a plugin bump that raises the requirement fails the PR. Run a device build after adding
any plugin, not only tests.
