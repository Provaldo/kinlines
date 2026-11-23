# ISSUE-003 — App "crashes" on the emulator / `flutter run` can't attach

- **Date:** 2026-11-23
- **Area:** android / tooling
- **Status:** Workaround

## Symptom
- `flutter run` printed `Exception attempting to connect to the VM Service: HttpException: Connection closed before full
  header was received` repeatedly.
- The app showed the splash screen and disappeared. Logcat had no Dart error, only
  `lowmemorykiller: Kill 'app.circles.dev' … reason: min watermark is breached`. The launcher and Google services were
  being killed too.

## Root cause
The Pixel 8 AVD was created with 2 GB RAM. After a long session the guest ran out of memory and the low-memory killer
killed the foreground app. It was not a bug in the app. The VM-service failure is the same starved guest (plus adb port forwarding on Windows).

## Fix
Cold-boot the emulator with more RAM:
`<sdk>/emulator/emulator -avd Pixel_8 -no-snapshot-load -memory 4096`
(or set RAM to 4 GB in Android Studio → Device Manager → Edit).

## Prevention
Before blaming the code, check logcat for `lowmemorykiller` / `has died`. Setup guide recommends ≥ 4 GB emulator RAM.
