# ISSUE-002 — Gradle can't auto-install the Android NDK

- **Date:** 2026-11-23
- **Area:** build / tooling
- **Status:** Workaround

## Symptom
The first `flutter build apk` failed with
`Android sdkmanager did not install NDK 28.2.13676358 into C:\Users\<you>\AppData\Local\Android\sdk.`

## Root cause
The project's plugins (sqlite3 build hook, secure storage) need the NDK version that Flutter pins. The legacy `sdkmanager`
is deprecated in favour of the new Android CLI (`android sdk …`), and Gradle's auto-install did not fetch the NDK.

## Fix
Installed it manually:
`<sdk>/cmdline-tools/latest/bin/android sdk install "ndk;28.2.13676358"`.

## Prevention
Documented in `docs/engineering/setup.md`. When Flutter bumps `flutter.ndkVersion`, install the new version the same way.
CI (GitHub-hosted Ubuntu runners) already has NDKs preinstalled.
