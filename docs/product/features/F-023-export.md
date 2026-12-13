# F-023 — Export

- **Status:** Draft
- **Milestone:** M10
- **Personas:** P1, P2
- **Related:** F-013 (backup: files leave the app the same way), F-012 / BR-LOCK-06 (unlock again), F-015
  (vCard codec), ADR-0019 (share sheet), ADR-0021 (save to device), ADR-0003 (local-first), BR-EXPORT-*

## Problem / user story
As P1, I want to take parts of my data out of Kinlines into other apps (birthdays and name days into my calendar, my
people into my phone's contacts, my notes and interactions into a spreadsheet), choosing what and for which circles,
so that the data is useful outside the app and I'm never locked in.

A backup (F-013) is for restoring Kinlines; it is encrypted and only Kinlines can read it. An export is the opposite:
plain, standard files that other apps open, for the parts the user picks.

## Scope
**In:**
- **Settings → Backup & data → Export** (new entry, under Back up now).
- **Choose what** (one or more): Birthdays · Name days · Important dates · Contacts · Notes · Interactions.
- **Choose circles:** all (default) or some, with the circle chips used elsewhere (BR-PERSON-08).
- **Formats** (owner, 2026-12-13): the three date kinds → one **calendar file** (`.ics`), every date a yearly
  all-day event where it repeats; Notes → **`.csv`**. Contacts and Interactions: proposal below (open questions).
- **Unlock again** first when the app lock is on (owner, 2026-12-13; BR-LOCK-06 extended), and a short warning that
  the files are not encrypted.
- The files leave the app only as the user chooses: **Save to device** or **Share** (as backups, F-013); temporary
  copies are deleted afterwards.

**Out:**
- Importing these files back (Kinlines reads only its own backups and contact cards, F-013 / F-015).
- Facts, gift ideas, reconnects, goals, important people, my cards (could follow later; not asked for).
- Automatic or scheduled exports, syncing with a calendar, writing into the phone's calendar or contacts directly
  (no calendar / contacts write permission; the user opens the file in the app of their choice).
- Reminders inside the calendar file (the calendar app's own defaults apply; open question 5).

## UX
- **Settings → Backup & data → Export** (`settings-export`) → if the lock is on, unlock (biometric or PIN) → the
  **Export** screen (`screen-export`):
  - **What to export**: six checkboxes (`export-kind-<kind>`), none ticked at first. Under each, the count for the
    current circle choice ("12 birthdays", "45 people"), so the user sees what's in it.
  - **Circles**: "All circles" chip (`export-circle-all`, selected) and one chip per circle (`export-circle-<id>`).
  - A note: "These files are not encrypted. Anyone with the file can read it." (muted, with a lock-open icon)
  - **Export** (primary, `btn-export`), disabled until something with a count above zero is ticked.
- **Export** → the app makes one file per format (below) → the same bottom sheet as backups: **Save to device** ·
  **Share** · Cancel. Share sends all files at once; Save to device asks for each file's place in turn.
- **Nothing to export** (every ticked kind is 0 for these circles): the button stays disabled; the counts say why.
- **Errors** (a file couldn't be written or saved): a snackbar "Couldn't export. Try again."; nothing is left behind.
- File names: `kinlines-dates-2026-12-13.ics`, `kinlines-contacts-2026-12-13.vcf`,
  `kinlines-notes-2026-12-13.csv`, `kinlines-interactions-2026-12-13.csv`.

## Data
Read only; no schema change. Person (names, `notes`, `circle_id`, `archived_at`), ImportantDate (`kind`, `label`,
`date`, `recurrence`), ContactMethod, Interaction (`occurred_at`, `medium`, `initiated_by`, `notes`), Circle (names).
Soft-deleted rows are never exported.

## Business rules
New, Draft (in `business-rules.md`):
- **BR-EXPORT-01**: what can be exported, the formats, and which people count (circle choice; archived people and
  people in turned-off circles).
- **BR-EXPORT-02**: the calendar file.
- **BR-EXPORT-03**: the CSV files (including spreadsheet-formula escaping).
- **BR-EXPORT-04**: unlock again, the warning, and no copies left behind.
Uses: BR-LOCK-06 (extended to Export), BR-BACKUP-02 (temporary files), BR-DATE-01/03, BR-PERSON-03 (names, order),
BR-PERSON-08 (circle chips).

## Acceptance criteria
- [ ] **AC1** — Given the lock is on, when the user opens Export, then they must unlock first; with the lock off, the
  screen opens directly. (BR-EXPORT-04, BR-LOCK-06)
- [ ] **AC2** — The Export screen lists the six kinds unticked with their counts for the chosen circles; Export is
  disabled until a ticked kind has a count above zero. (BR-EXPORT-01)
- [ ] **AC3** — Choosing circles changes the counts and the files: only people in the chosen circles are exported.
  (BR-EXPORT-01)
- [ ] **AC4** — Birthdays + Name days + Important dates → one `.ics`: every date is an all-day event titled with the
  person's name and the kind ("Maria's birthday"), yearly dates repeat every year, one-off dates appear once, a date
  without a year still repeats, 29 February falls on 28 February in other years. Google Calendar and Samsung
  Calendar import it without errors (manual QA). (BR-EXPORT-02)
- [ ] **AC5** — Exporting the same dates twice gives each event the same identifier, so a calendar that updates by
  identifier doesn't duplicate them. (BR-EXPORT-02)
- [ ] **AC6** — Notes → `.csv` with a header row, one row per person with notes, UTF-8 so Greek opens correctly in
  Excel and Google Sheets. (BR-EXPORT-03)
- [ ] **AC7** — A note or interaction text starting with `=`, `+`, `-`, `@`, a tab or a return is written so a
  spreadsheet shows it as text, never runs it as a formula; commas, quotes and line breaks survive. (BR-EXPORT-03)
- [ ] **AC8** — Save to device and Share work as for backups; Cancel exports nothing; no temporary file is left
  after saving, sharing, cancelling or a restart. (BR-EXPORT-04, BR-BACKUP-02)
- [ ] **AC9** — The screen meets ADR-0013 (labels, contrast, 200 % text, TalkBack reads each checkbox with its
  count) in light and dark, English and Greek.
- [ ] AC10, AC11 — Contacts and Interactions: written once their formats are decided (open questions 1–2).

## Test plan
- Unit (domain, pure): calendar encoder (yearly / one-off, unknown year, 29 Feb, line folding at 75 octets, escaping
  of `,` `;` `\` and line breaks, stable UIDs); CSV encoder (quoting, formula escaping, BOM); selection and counts
  by circle.
- Widget: Export screen (AC1–AC3, AC8, AC9), with fake files and a fake lock.
- Golden: none (a plain form).
- E2E (Maestro): `e2e/maestro/export.yaml` (tick Birthdays, one circle, Export, Cancel).
- Manual QA: `docs/qa/F-023.md`: open the `.ics` in Google Calendar and Samsung Calendar, the `.csv` in Excel and
  Google Sheets, the `.vcf` in Contacts, in English and Greek.

## Open questions
1. **Contacts format.** Not decided yet. Proposal: a contacts file (`.vcf`, vCard 3.0, the same codec as sharing a
   card in F-015): name, phone numbers, emails, messaging handles, birthday. It opens in the phone's Contacts or
   Google Contacts.
2. **Interactions format.** Proposal: a `.csv` like the notes: date, person, circle, how (call, message…), who
   reached out, notes.
3. **What are "notes"?** The free-text *Notes* field on each person only, or also the facts (likes, dislikes,
   inside jokes…) and the important people? Proposal: the person's Notes field, plus facts as more rows, with a
   "type" column (sensitive facts left out unless a box is ticked).
4. **Which people count?** Proposal: archived people left out; people in a turned-off circle left out unless that
   circle is chosen on purpose.
5. **Reminders in the calendar file?** Proposal: none; the calendar app uses its own default reminders, so nobody gets
   alerts twice (Kinlines already reminds them).
6. **Several files at once.** With dates, notes and contacts ticked, the user gets three files. Proposal: Share sends
   all three together; Save to device asks for each in turn. Alternative: one `.zip` (one save, but the phone must
   unzip it before Calendar or Contacts can open the files).
