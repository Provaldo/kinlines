# ISSUE-017 — Merge sometimes said "The backup couldn't be restored"

- **Date:** 2026-12-06
- **Area:** db / backup
- **Status:** Resolved

## Symptom
Emulator merge test (F-013 AC5/AC6, two installs on a Pixel 8 emulator): Restore → right password → Merge showed
"The backup couldn't be restored. Nothing was changed." 3 times out of 4 without a debugger attached; with the
debugger it never happened (4 tries). No data was lost (the transaction rolled back, BR-BACKUP-07). Nothing in the
device log said why: `AppLogger` wrote only to `dart:developer`, which a phone without a debugger never shows.

## Root cause (most likely: the device log had nothing to confirm it)
Restoring attaches the backup to the app's own connection as `restore` several times (open → check the version →
merge). `_detach` swallowed every `SqliteException`, so a DETACH that failed (the connection still busy with the
schema) left `restore` attached, and the next `ATTACH … AS restore` failed with "already in use" — which the engine
reported as an unreadable backup. A unit test that leaves `restore` attached reproduces the exact message.

## Fix
- `BackupEngine._attach` detaches a leftover schema of the same name first; `_detach` only runs when the schema is
  attached (`PRAGMA database_list`) and logs a failure instead of hiding it.
- `AppLogger.error` also prints one line to the device log in every build, with the error's kind only (type and
  SQLite code, never its text: an ATTACH error holds the backup password). An attach failure logs its code only.

## Prevention
Tests: "open then merge, twice, leaves nothing attached" and "a backup left attached does not block the merge"
(`backup_engine_test.dart`). If a restore still fails on a phone, `adb logcat -s flutter` now shows the kind.
