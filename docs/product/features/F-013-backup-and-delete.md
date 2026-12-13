# F-013 — Backup, restore and delete all data

- **Status:** Done (phone checks passed 2026-12-07; iPhone checks with the M9 release)
- **Milestone:** M8
- **Personas:** P1, P2
- **Related:** ADR-0021, ADR-0003 (local-first), ADR-0009 (encrypted DB), ADR-0019 (no INTERNET, incoming files),
  BR-BACKUP-*, BR-DATA-01/02, F-007 (reminders), F-010 (phone contact links), F-012 (app lock)

## Problem / user story
As someone whose relationship notes live only on my phone, I want to save an encrypted copy of everything and bring
it back on a new or reset phone, so that I don't lose years of notes. And I want to be able to erase everything in
Kinlines in one go.

Kinlines has no cloud and no INTERNET permission (ADR-0019), so the backup is a **file the user keeps** (in Drive,
iCloud Files, a computer, an email to themselves). Kinlines never sends it anywhere itself.

Owner direction (2026-11-25): restoring **merges into existing data by default**; the user is asked whether they'd
rather **replace** their data, and replace must be **hard to press by mistake**.

## Scope
**In:**
- **Settings → Backup & data** (new section) with:
  - **Back up now** — choose a password → **Save to device** (the phone's "save file" screen: Downloads, Drive,
    iCloud Drive…) or **Share** (share sheet, e.g. email to myself). Shows "Last backup: 3 days ago" afterwards.
  - **Restore from a backup** — pick the file → enter its password → see what's in it → **Merge** or (behind a
    second, deliberate step) **Replace**.
  - **Delete all data.**
- ~~Opening a `.circlesbackup` file with Circles from a files app~~ — postponed (2026-11-25): Android only offers
  "Open with" for registered file types, and `.circlesbackup` has none; **Restore from a backup** covers it.
- **Backup contents:** everything in the database: circles, people, contact methods, facts, important people,
  dates, interactions, follow-ups, goals, my cards, and settings except the security and device ones (BR-BACKUP-05).
- **Password:** at least 8 characters, entered twice, with show/hide. "This password can't be recovered. Without it
  the backup can't be opened." No password hints are stored in the file.
- **Merge** (default): adds what's new, updates what changed later in the backup, keeps everything else
  (BR-BACKUP-03).
- **Replace:** deletes all current data and puts the backup's in its place. Hard to press by mistake (UX below,
  BR-BACKUP-04).
- **After a restore:** reminders are re-scheduled (F-007); a summary snackbar ("Added 120 people, updated 4").
- **Delete all data:** erases the database and its key, all settings, the PIN and app lock, my cards and scheduled
  reminders; the app restarts as on first install (BR-DATA-02). Same deliberate confirmation as Replace.
- Asks for the app lock first when it's on (BR-LOCK-06): back up, replace, delete all.

**Out (later):**
- Automatic / scheduled backups and "you haven't backed up in 30 days" nudges (possible M9 or later).
- Cloud backup or sync (ADR-0003 "later", needs INTERNET and its own ADR).
- Spotting duplicates that were added separately on two phones (different IDs, same person) after a merge.
- Export to CSV / vCard for use in other apps.
- Partial backups (one circle).

## UX
- **Back up now** → *Set a backup password* (password, repeat, warning) → **Create backup** (progress) → bottom
  sheet: **Save to device** · **Share** · Cancel. The file is named `kinlines-backup-2026-11-25.kinlinesbackup` (ADR-0026; older `.circlesbackup` files still restore). The
  temporary copy is deleted once the save or share finishes (and on the next start, if the app was killed).
- **Restore from a backup** → file picker → *Enter the backup password* (wrong password: "Wrong password or not a
  Kinlines backup"; the file stays selected) → **Restore screen**:
  - "Backup from 25 Nov 2026, 18:40", counts ("312 people · 1,204 interactions · 87 follow-ups …").
  - Explanation: "Merging adds people and notes from the backup and keeps everything you have now. If something was
    changed in both places, the newer version is kept."
  - Primary button **Merge into my data**.
  - Far below, after a divider, a low-emphasis text button in the error color: **Replace my data instead…**
- **Replace confirmation** (a full-screen dialog, not a small alert):
  - Title "Replace all your data?"; "Everything now in Kinlines (312 people, 1,204 interactions…) will be
    permanently deleted and replaced by the backup. This can't be undone."
  - A link **Back up my current data first** (runs Back up now, then returns here).
  - A text field: **Type REPLACE to confirm** (the word is localized, e.g. Greek «ΑΝΤΙΚΑΤΑΣΤΑΣΗ»; case- and
    accent-insensitive, BR-BACKUP-04).
  - **Cancel** (default focus) and **Replace**, which stays disabled until the word matches, then asks for the app
    lock if it's on.
  - No "hold to confirm" (hard with TalkBack and motor impairments); typing a word is accessible and deliberate.
- **Delete all data** (Settings → Backup & data, at the bottom, error color) → full-screen dialog like Replace:
  what will be erased, **Back up first**, **Type DELETE to confirm** (localized «ΔΙΑΓΡΑΦΗ»), Cancel / Delete → app
  lock if on → the app restarts on its first screen.
- **Newer backup:** a backup from a newer Kinlines version says "This backup was made with a newer version of
  Kinlines. Update the app to restore it." Older backups are upgraded on the fly (BR-BACKUP-06).
- Flow: `design/ux-flows.md` Flow 6 (new phone) is added with this spec.

## Data
- **Backup file** (ADR-0021): a SQLCipher database encrypted with a key derived from the backup password, extension
  `.kinlinesbackup`. It holds a copy of the app's tables at the current schema version plus a `backup_info` table:
  `format_version`, `schema_version`, `created_at` (UTC), `install_id`, row counts. (No app version: reading it
  needs a new package, and the schema version is what restoring depends on.)
- `app_settings` new keys (no schema change): `install_id` (random UUID made on first start; tells whether a backup
  came from this install), `last_backup_at` (UTC).
- Nothing about backups is stored anywhere except `last_backup_at`; the password is never stored.

## Business rules
BR-BACKUP-01 … 07 (Approved), BR-DATA-02 (Approved, replaces the "delete all data" part of BR-DATA-01).

## Acceptance criteria
- [x] **AC1** — Back up now with a matching ≥ 8-character password creates a `.kinlinesbackup` file that can be saved
  to device or shared; `last_backup_at` updates; the temporary copy is deleted. (BR-BACKUP-01/02)
- [x] **AC2** — The file can't be opened without the password (it isn't a readable SQLite file and no plain text
  from the data appears in its bytes — test with a known name).
- [x] **AC3** — Restoring a backup with the right password shows its date and counts; a wrong password or another
  file says so and changes nothing.
- [x] **AC4** — Merge into an empty app gives exactly the backup's data (round trip of every table, Greek text).
- [x] **AC5** — Merge into existing data: rows only in the backup are added; rows in both keep the newer
  `updated_at`; rows only here are kept; deletions newer in the backup are applied; default circles are matched by
  their key; nothing is duplicated when the same backup is merged twice. (BR-BACKUP-03)
- [x] **AC6** — A merged backup from another install drops its people's phone-contact links (F-010) and keeps this
  phone's settings; one from this install keeps the links. (BR-BACKUP-03/05)
- [x] **AC7** — Replace is reachable only through *Replace my data instead…* and enabled only after typing the
  confirmation word; Cancel has default focus; it replaces all data and keeps this phone's security / device
  settings. (BR-BACKUP-04/05)
- [x] **AC8** — A failed or interrupted restore (bad file, error halfway, app killed) leaves the data exactly as
  before. (BR-BACKUP-07)
- [x] **AC9** — An older backup restores after upgrading; a newer one is refused with "Update the app". (BR-BACKUP-06)
- [x] **AC10** — After a restore, reminders match the restored data (F-007).
- [x] **AC11** — Delete all data, after typing the word (and the app lock if on), leaves an app identical to a fresh
  install: seeded circles only, no settings, no PIN, no scheduled notifications, a new database key. (BR-DATA-02)
- [x] **AC12** — Back up, Replace and Delete all ask for the app lock first when it's on. (BR-LOCK-06)
- [x] **AC13** — ADR-0013: TalkBack, 200% text, light/dark, Greek on all new screens.

## Test plan
- Unit: merge rules (BR-BACKUP-03) table by table on in-memory databases; confirmation-word matching (Greek accents,
  case); backup-info validation (BR-BACKUP-06).
- Drift / integration: export → import round trip on every table; wrong password; truncated file; old-schema backup
  (a fixture made at schema v11 and checked in); transaction rollback on a forced error.
- Widget: restore screen (Merge primary, Replace hidden behind the second step), confirmation dialogs, delete all.
- Manual QA: `docs/qa/F-013.md`: save to Downloads and Drive, share by email, restore on a second emulator / phone,
  Replace and Delete on device, Android ↔ iPhone backup.

## Open questions
1. ~~Settings in Replace?~~ Replace brings the backup's general settings (reminder time, Reach out summary, phone
  region) but never the security / device ones; Merge keeps this phone's settings (owner, 2026-11-25).
2. ~~Password rules?~~ 8 characters minimum, no complexity rules, no strength meter in v1 (owner, 2026-11-25).
3. ~~Merge or replace?~~ Merge by default; replace behind a deliberate step (owner, 2026-11-25).

## Change 1 (owner, phone check 2026-12-06)
- **Circles turned off came back on** after a restore onto a fresh install: its seeded default circles were created
  after the backup's changes, so "newer wins" kept them. A row never changed on this phone now takes the backup's
  version (BR-BACKUP-03).
- **Settings question:** after Merge, or after Replace's typed word and lock, a dialog `dialog-restore-settings` asks
  "Restore your settings too?" — **Data only** / **Data and settings**; dismissing it restores nothing
  (BR-BACKUP-05). Before, Merge never restored settings and Replace always did.
- [x] **AC14** — Professional turned off on phone A, backup restored onto a fresh phone B with Merge → Professional
  is off on B.
- [x] **AC15** — Merge → Data and settings → the backup's reminder time and language; this phone's lock unchanged.
  Replace → Data only → this phone's settings unchanged.

## Change 2 (owner, phone check 2026-12-07): one restore question, two checkboxes
- The question after Merge, or after Replace's typed word and lock, becomes **"Also restore:"** (`dialog-restore-settings`)
  with two checkboxes, both unticked: **Settings** (`check-restore-settings`; language, reminder times, the weekly
  plan; never this phone's security settings) and **Usage numbers** (`check-restore-usage`; F-017 change 6; only
  when the backup has them). **Restore** (`btn-restore-go`) goes on; **Cancel** (`btn-restore-extras-cancel`) or
  dismissing restores nothing (BR-BACKUP-05).
- [x] **AC16** — Merge → nothing ticked → data only, as before; Settings ticked → AC15 behaviour; Usage numbers ticked
  → the backup's usage numbers replace this phone's.
