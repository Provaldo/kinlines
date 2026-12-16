# ADR-0021 — Backup file format and saving / opening files

- **Status:** Accepted
- **Date:** 2026-11-25
- **Deciders:** Owner
- **Scope:** Product + Flutter

## Context
F-013 needs a password-protected backup of all data that the user saves outside the app and later merges or
restores, possibly on another phone or platform (Android ↔ iPhone, and maybe a React Native port, ADR-0002). The
app has no INTERNET permission (ADR-0019), so the file leaves only through the system's save screen or share sheet.
The database is already SQLCipher through `package:sqlite3` (ADR-0009).

## Options considered
**Format and encryption**
1. **An encrypted SQLCipher database file.** Export: `ATTACH` a new file with a `KEY` derived by SQLCipher from the
   password (SQLCipher 4: PBKDF2-HMAC-SHA512, 256,000 iterations, AES-256 with per-page HMAC), copy every table,
   add a `backup_info` table, `DETACH`. Import: attach with the password (a wrong one fails with "file is not a
   database"), read with plain SQL. Native speed, **no new package**, authenticated encryption, same schema as the
   app, and SQLCipher exists for React Native too.
2. **JSON + `cryptography` package** (Argon2id + AES-GCM): a readable, schema-independent format, but a new
   crypto dependency, pure-Dart Argon2 is slow on phones (or needs `cryptography_flutter`), and the merge would need a
   second mapping of every table.
3. Plain ZIP / JSON with no password: unacceptable for this data (security-privacy principle 3).

**Older backups**
- A backup made at an older schema is copied to a temporary file, opened as a drift database with the backup
  password as its key, and upgraded by the **normal app migrations** (already tested per version), then imported.
  A backup with a newer schema than the app is refused.

**Saving and opening files**
1. **Own channel `app.kinlines/files`**: Android `ACTION_CREATE_DOCUMENT` / `ACTION_OPEN_DOCUMENT` (Storage Access
   Framework: Downloads, Drive, any provider, no storage permission), iOS `UIDocumentPickerViewController` (export /
   import). Small native code, same pattern as `app.kinlines/incoming` (ADR-0019).
2. `file_picker` package: covers it, but large, many platforms we don't build, and its source must be checked for
   network code; more than we need for two calls.
3. Share sheet only (`share_plus`, already in use): easy, but no plain "save to Downloads" on Android.

## Decision
- **Option 1 (SQLCipher file)**, extension `.circlesbackup`, `backup_info.format_version = 1`.
- Export is done on a background isolate into the app's cache directory, handed to the save screen or the share
  sheet, and deleted afterwards (and at start-up if left over).
- Merge / replace run inside **one transaction** on the app database with the backup attached; any error rolls back
  everything (BR-BACKUP-07).
- Files: **own `app.kinlines/files` channel** for save / open, plus **`share_plus`** for Share. `.circlesbackup` is
  added to the incoming-file intent filters / document types (best effort on Android).
- Behind interfaces in `core/platform` (`FileSaver`, `FileOpener`) and a `BackupService` in a new
  `features/backup` (export, inspect, merge, replace, delete all), tested on in-memory and temp-file databases.
- **Delete all data** closes the database, deletes the file (plus `-wal` / `-shm`), deletes the DB key and all
  secure-storage entries, cancels all notifications, clears `app_settings`, and restarts into a freshly keyed,
  seeded database (crypto-erase: the old key is gone even if flash storage keeps old blocks).

## Implementation notes (2026-11-25, F-013)
- Export uses SQLCipher's `sqlcipher_export()` into a file ATTACHed with `KEY '<password>'` (SQLCipher's own KDF);
  drift's background connection keeps the work off the UI thread.
- Merge matches rows by `id` (goals by `owner_type, owner_id`, default circles by `default_key`), compares
  `julianday(updated_at)`, and defers foreign keys to the commit. A backup from another install loses its F-010 phone
  links; this phone's links and default card stay.
- An older backup is upgraded by opening a temporary copy as an `AppDatabase` (normal migrations), then attached.
- **Delete all data** resets in place instead of deleting the file and restarting: one transaction deletes every
  row (with `secure_delete`), re-seeds the defaults, `VACUUM`s, then **`PRAGMA rekey`** moves the file to a new random
  key; the old key is deleted. The new key is saved as *pending* first, and start-up tries it if the current key
  fails, so an interruption can't lock the app out. Same crypto-erase effect, no app restart plumbing.
- Interfaces: `BackupFiles` (save / share / pick) in `core/platform`, `BackupEngine` + `BackupService` in
  `features/backup`. No new package.
- "Open with Circles" for `.circlesbackup`: postponed (no registered MIME type on Android).
- **F-023 export (2026-12-16):** exports leave the app the same way. `BackupFiles.shareAll` sends several files at
  once with their types (`text/calendar`, `text/x-vcard`, `text/csv`); Save to device calls `saveAs` once per file.
  Android's save screen is still asked for `application/octet-stream`, so it keeps the `.ics` / `.vcf` / `.csv`
  name as given. No native change, no new package.

## Consequences
- Positive: no new package; strong, standard encryption; restores reuse the migrations we already test.
- Negative / trade-offs: the backup isn't human-readable (a CSV / vCard export is a separate, later feature); the
  password can't be recovered; a future non-SQLite app would need SQLCipher to read backups.
- Follow-ups: a checked-in schema-v11 backup fixture for upgrade tests; every future schema bump keeps old backups
  restorable (add to the schema-change checklist in ADR-0009's consequences); iOS Swift for the document picker is
  compiled only on Codemagic.
