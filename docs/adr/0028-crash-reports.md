# ADR-0028 — Crash reports kept on the phone, sent only by the user

- **Status:** Proposed (direction chosen by the owner 2026-12-16: option B; details below to approve)
- **Date:** 2026-12-16
- **Deciders:** Owner
- **Scope:** Product + Flutter + service
- **Related:** ADR-0003 (local-first), ADR-0023 / ADR-0024 (usage counts, reports to our own endpoint),
  F-025, BR-CRASH-*, [usage-api-threat-model](../engineering/usage-api-threat-model.md)

## Context
The store readiness checklist (release-process.md) asks for crash reporting that is opt-in and carries no personal
data. Kinlines promises "remember, don't track": nothing leaves the phone unless the user sends it (BR-USAGE-03).
Play Console's Android vitals already shows crashes and ANRs of store installs with no code, but only for native
crashes and ANRs, not for Dart errors that the Flutter engine catches (a broken screen, a failed save), which are
the likely bugs.

## Options considered
1. **A crash reporter package (Sentry, Firebase Crashlytics).** Mature: symbolication, grouping, dashboards. But a
   third-party SDK talks to its own servers, adds a processor to the privacy policy, and pulls in more code that
   can send by itself (the T15 spike already had to block Google telemetry). Opt-in is possible but the SDK is
   always shipped.
2. **On-device crash log, sent by the user through our endpoint (chosen).** No new package. The app records Dart
   errors locally, without their messages; the user sees exactly what would be sent and sends it with one tap, to
   the existing Cloudflare Worker, signed with the existing install key (ADR-0024).
3. **Android vitals only.** No work; misses Dart errors and the friends test's sideloaded builds.

## Decision
**Option 2** (owner, 2026-12-16).

- **Capture:** `FlutterError.onError` and `PlatformDispatcher.instance.onError` (plus `runZonedGuarded` in
  `bootstrap`) hand errors to one `CrashRecorder`. Native crashes and ANRs stay with Android vitals / Xcode
  Organizer.
- **What is kept (no personal data):** the error **type** (e.g. `StateError`), the **stack frames** (package,
  file, line, function; frames outside `package:kinlines` and `dart:` reduced to the package name), app version,
  build, flavor, OS and OS version. The error **message is never kept**: messages can hold user text (a
  `FormatException` repeats its input). No device model, no locale, no time zone, no ids from the database.
  Keeping the message and showing it on the preview was considered (owner, 2026-12-16) and dropped: messages can
  carry names and notes (drift's `SqliteException` lists the values of the failing statement), so the log would
  need the encrypted database instead of a plain file, plus a way to leave messages out and server-side handling
  of personal data. Not worth it for v1.
- **Grouping:** one entry per signature (type + top 5 app frames), with a count and first/last day seen. At most 20
  entries; entries older than 90 days are dropped.
- **Where:** a small JSON file in the app's private support folder, **not** the encrypted database: the database
  may be the thing failing, and the log must survive it. It holds no personal data, so it needs no encryption. It
  is never in a backup and is erased by Delete all data.
- **Builds are not obfuscated:** the source is public, and plain frames need no symbol files to read.
- **Sending:** only from Settings → Problem reports, when the user taps Send on a preview showing the exact JSON
  (as BR-USAGE-03), with an optional comment of the user's own (at most 2 000 characters). Same sender class,
  same signing key and Worker; a new `POST /v1/crashes` endpoint with strict validation, the same rate limits and
  the same 6-month deletion. Sent entries are removed from the phone.
- **Threat model:** the endpoint is added to usage-api-threat-model.md before it is built (new input, same
  controls).

## Consequences
- Positive: no new package or processor; the privacy promise stays one sentence; the user sees every byte sent;
  reuses the tested sender, key and Worker.
- Negative: fewer reports than an automatic reporter (only users who choose to send); no native crash traces; we
  build grouping and the preview ourselves; a crash in `bootstrap` before the recorder exists is lost.
- Follow-ups: F-025 spec; `crash-report-format.md`; Worker endpoint + tests; privacy policy and Data Safety form
  mention "crash reports, only if you send them".
