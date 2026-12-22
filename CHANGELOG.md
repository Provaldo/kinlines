# Changelog

All notable changes are documented here. Format: [Keep a Changelog](https://keepachangelog.com/), versioning: SemVer.

## [Unreleased]
### Added
- F-026: Settings → **Appearance**: Light / Dark / System and seven colour themes (Periwinkle, Sand, Sky, Sage, Rose,
  Cocoa, Night) with their own page, card, text and bottom-bar colours (ADR-0029). Both choices are counted as
  settings changed and sent in the usage report as `prefs` (format 2); the usage server accepts formats 1 and 2.
### Changed
- Internal names follow the app name (ADR-0026 amendment): repository `Provaldo/kinlines`, Dart package `kinlines`,
  Android namespace `app.kinlines`, platform channels `app.kinlines/*`, usage headers `X-Kinlines-*` (the Worker
  still accepts `X-Circles-*` from older builds). The database file and its key names keep "circles".
- F-017 change 7 (ADR-0024): **Send** sends the usage report to our own server (`kinlines-usage.provaldo.workers.dev`)
  over HTTPS, signed with this install's key from the Android Keystore / iOS Secure Enclave. Send by email and Share
  another way are gone. Not sent: a message, the answers stay, nothing is retried by itself. The comment stops at
  2,000 characters. The app now has INTERNET; ML Kit's telemetry stays blocked (ACCESS_NETWORK_STATE and
  TransportBackendDiscovery removed), and `check_rules` allows network code only in the sender. Delete all data
  forgets the key.
- New app icon and brand mark (owner, 2026-12-13): many threads braid into a lit trunk and open into a dotted crown.
  Android adaptive + themed (monochrome) icon, a DEV-labelled icon for the dev build, iOS icon set; source and
  generator in `shared/brand/`.
- The app is now **Kinlines** (ADR-0026): app id `app.kinlines` (dev `app.kinlines.dev`), name under the icon,
  every text that names the app (en, el), iOS permission texts. New backups are `kinlines-backup-….kinlinesbackup`;
  old `.circlesbackup` files still restore. Being a new app id, it installs next to the old app: back up there and
  restore in Kinlines. Code, folders and the circles feature keep their names.

### Added
- Project foundation: documentation structure, ADRs 0001–0011, AI development rules.
- Flutter app skeleton: dev/prod flavors (Android), Riverpod, go_router, l10n from `/shared/i18n`, placeholder theme,
  SQLCipher-encrypted drift database with a keystore-held key, GitHub Actions CI.
- Design system: tokens in `shared/design-tokens/tokens.json` (dark-first periwinkle palette, 8 circle accents,
  calm status colors, Manrope), generated Dart tokens, Material 3 light/dark theme, components AppButton,
  CircleChip, StatusBadge, PersonAvatar, AppCard, SectionHeader; Widgetbook catalog; golden, a11y and contrast tests.
- Tooling: riverpod_lint, project-rule checker, token freshness check in CI.

- F-002 Circles: 7 localized default circles, custom circles with a chosen color, rename, recolor, reorder
  (drag or menu / screen-reader actions), delete with moving people and undo. Settings screen, People · Settings
  navigation. Database schema v2 (circles, people) with migration tests; `shared/db/schema.sql`.

- F-001 People: add / edit (first, last, nickname, circle, notes), A–Z list with favorites on top, search that
  ignores case and accents (Greek + Latin), circle / favorites / archived filters, person page, archive and delete with
  undo, empty states, dev-only fake people. Components PersonTile, EmptyState, AppFilterChip.

- F-003 Facts and important people: typed facts (pinned, sensitive and collapsed until tapped; Health sensitive by
  default), important people linked to someone in the app (shown on both profiles with the reverse relation) or a
  free-text name, with edit / delete / undo. Component FactCard. Database schema v3.

- F-004 Important dates: birthdays, anniversaries, name days and custom dates (optional year, yearly or once), next date
  highlighted on the profile, and the **Upcoming** tab (next 60 days: Today / This week / Later, countdown, age turning).
  Database schema v4 (`important_dates`; unused `people.birthday` removed).

- F-005 Interactions: log a call / message / meeting (medium, time, who reached out, notes) from the person page or
  the People tab's + menu with a person picker; chat-bubble timeline with month separators (latest 5 + See all);
  edit / delete with undo; "last contacted" on profiles and list rows; People sort A–Z / Longest since contact.
  Component InteractionItem. Database schema v5.

- F-006 Follow-ups: plan a day (Today / Tomorrow / In a week / date) with optional topics from the profile, right
  after logging an interaction, or the + menu; overdue follow-ups at the top of Upcoming and the profile; Done /
  Dismiss with undo; logging offers to mark due follow-ups as done. Database schema v6.

- F-007 Reminders: local notifications for birthdays and anniversaries (1 week before + on the day), name days and
  custom dates (on the day) and follow-ups, at a daily reminder time (default 09:00). Per-circle rules per kind of
  date and for follow-ups; per-date "Remind me" override (date → circle → default). Settings → Reminders (master
  switch, time, permission state), in-context permission explainer, tap opens the person, lock-screen text hidden.
  Next 60 days / at most 60 scheduled, re-synced on changes and at midnight. Database schema v7 (app settings, circle
  rules, nullable date offsets). Android compileSdk 37 (ISSUE-006).

- Custom reminder times (F-007 change 1): "On the day" and "1 week before" pills that toggle independently, plus custom
  reminders "n hours / days / weeks / months before" (0–9, up to 5 per date), for each date and in circle rules. Hours
  count back from midnight at the start of the day, explained in the picker. Database schema v8 (existing choices
  converted).

- F-008 Contact goals: a goal per circle ("n per week / month / quarter / year", on/off, preferred ways to get in
  touch) with defaults (Close Friends, Family, Romantic, Flirts 1/week; Friends 2/month; Business 1/quarter), Settings →
  Contact goals, per-person override (Circle goal / Custom / No goal), status On track · Due soon · Due today · Overdue
  on the person page and Overdue / Due today badges in the People list. New people become due one interval after being
  added. Database schema v9.

- F-009 Reach out: a new first tab and home screen listing who to get in touch with today, in sections Today (dates and
  follow-ups) · Overdue (most overdue relative to the goal first) · Due today · Coming up, one card per person with every
  reason, last contact and preferred ways, and a Log button. Daily summary notification "N people to reach out to" at
  the reminder time for the next 7 days (no names; switch in Settings → Reminders); tapping it opens Reach out.
- F-012 App lock: Settings → Security turns on a lock with a PIN (4–8 digits, simple runs refused) and, if the
  phone has them, fingerprint or face (the PIN stays as a backup). Locks on every start and after a chosen time in
  the background (Immediately / 30 s / 1 min default / 5 / 15 min / 1 h). Wrong PINs: waits from 30 s after 5 tries,
  doubling up to 15 min, kept across restarts. Forgot PIN: confirm with the phone's screen lock, then a new PIN.
  Turning the lock off and changing the PIN or method ask first. "Hide content in recent apps". New `PinPad` /
  `PinDots` components; packages `local_auth`, `crypto` (ADR-0020).
- F-013 Backup & data: Settings → Backup & data. **Back up now** makes a password-encrypted `.circlesbackup` file
  (SQLCipher, password of 8+ characters, never stored) and hands it to the system's save screen or the share sheet;
  "Last backup" is shown. **Restore from a backup** picks a file, asks its password, shows its date and counts, and
  **merges** by default (newer changes win, nothing is duplicated, this phone's settings stay); **Replace** sits
  apart and needs the word REPLACE typed. **Delete all data** (typed DELETE) erases everything, re-seeds a fresh
  install and moves the database to a new key; it's also the way out of a forgotten PIN on a phone without a screen
  lock. Back up, Replace and Delete all ask for the app lock first. New `AppPasswordField`, `AppButton`
  `destructiveText`. No new packages (ADR-0021).

### Fixed
- Unselected chips (e.g. Today / Tomorrow in the follow-up sheet) were invisible in bottom sheets; they now have an
  outline (>= 3:1 contrast). New size token `outline` (1 px).
- "Add follow-up" in the "Interaction logged" message did nothing after logging from a Reach out card (the card was
  already gone). Snackbars now have a close button, close by themselves after 4 s (kept open while a screen reader is
  on) and close when you switch tabs.
- Lists and chip rows can be scrolled by dragging with a mouse (emulator, desktop), not only by touch.
- Snackbars (Undo, "Interaction logged") covered the People tab's + button; tab pages now have their own messenger.
- Forms could save stale values if Save was tapped before the next frame; they now validate at tap time.
- Material strings (dialogs, pickers) would not have been translated: switched to material_ui localizations (ISSUE-004).
