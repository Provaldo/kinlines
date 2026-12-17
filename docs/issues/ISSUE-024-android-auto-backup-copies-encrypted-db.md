# ISSUE-024 — Android Auto Backup could copy the encrypted database to a new phone without its key

- **Date:** 2026-12-16
- **Area:** android / db / security
- **Status:** Resolved

## Symptom
Found while designing F-025 (not seen by a user): the manifest didn't set `android:allowBackup`, so Android's
default applied: the app was eligible for Auto Backup to Google Drive and device-to-device transfer
(`dumpsys package` showed `ALLOW_BACKUP`).

## Root cause
Android copies an app's files (database, shared preferences) but not its Android Keystore keys. The database is
encrypted with a key wrapped by this phone's Keystore (ADR-0009), and `flutter_secure_storage` values are encrypted
the same way. On a new phone the restored `circles.db` and secure-storage entries can't be decrypted, and start-up
fails fast when the key is wrong (by design). The copy in Drive is encrypted, so it was never a privacy leak, but a
phone switch could leave the app unable to start until its data is cleared.

## Fix
`android:allowBackup="false"` (Android 11 and lower) and `android:dataExtractionRules="@xml/data_extraction_rules"`
excluding every domain for cloud backup and device transfer (Android 12+, where `allowBackup="false"` alone doesn't
stop device-to-device transfer). Moving to a new phone is done with Kinlines' own backup (F-013). Checked on the
A55: `ALLOW_BACKUP` gone from the package flags after installing.

## Prevention
`tool/check_rules.dart` (`no-auto-backup`) fails if either attribute is missing. Note in
`docs/engineering/security-privacy.md`.
