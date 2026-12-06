# F-004 — Important dates and the Upcoming tab

- **Status:** Done (2026-11-23)
- **Milestone:** M2
- **Personas:** P3 (never forget a birthday), P1 (anniversaries, name days, exams)
- **Related:** ADR-0003, ADR-0013, ADR-0014, BR-DATE-*, BR-REM-01/02, F-001, F-003, F-007 (reminders, M4)

## Problem / user story
As P3, I want to save birthdays and other important dates of my people and see what's coming up, so that I never
miss one.

## Scope
**In:**
- **Important dates** on a person: kind (birthday, anniversary, name day, custom with a label), date with **optional
  year**, repeats yearly or once. Add, edit, delete (with Undo). At most one birthday per person.
- Person page: the **next** important date at the top of the profile ("Birthday in 12 days · turns 30"), and an
  "Important dates" section listing all of them.
- **Upcoming tab** (new bottom-navigation tab): important dates in the next **60 days** across all people, grouped
  Today / This week / Later, with countdown, age turning / years together when the year is known. Tap → profile.
- Bottom navigation becomes **People · Upcoming · Settings** (updates F-001 AC17).
- Greek **name days** are entered by hand as kind "Name day" (decided; an automatic name-day calendar is a later
  feature).

**Out (later):**
- Notifications/reminders for dates (M4, F-007). The `reminder_offsets_days` column is created now, unused.
- Automatic Greek name-day calendar (bundled, offline; later feature).
- Importing birthdays from phone contacts (M6).

## UX
- **Date editor (bottom sheet):** kind chips (Birthday · Anniversary · Name day · Custom → label field); day + month
  pickers and an optional year ("I don't know the year"); "Repeats every year" switch (on by default; off only for
  custom). Uses the platform date-picker style for day/month (platform-respectful, principles.md).
- **Profile:** a highlighted line under the name for the next date within 60 days; section "Important dates" with rows
  "Birthday · 14 March 1996 · turns 30 in 12 days".
- **Upcoming tab:** sections Today / This week / Later (next 60 days). Rows: `PersonAvatar` + name + "Birthday ·
  turns 30" + date + "in 3 days". Empty state: "No dates in the next 60 days" + hint to add birthdays.
- Dates are shown in the app language's format (e.g. "14 Mar" / "14 Μαρ").

## Data
- `ImportantDate` (data-model.md): `id`, `person_id`, `kind`, `label?`, `date` (`YYYY-MM-DD` or `--MM-DD` when the year
  is unknown), `recurrence` (none | yearly), `reminder_offsets_days` (unused until M4), timestamps.
- **Change proposed:** the birthday lives **only** in `important_dates` (kind = birthday); the `people.birthday`
  column is dropped from the model (it was never used). One source of truth.
- Schema v4 (after F-003's v3): table `important_dates`; `people.birthday` dropped (table rebuild), migration + tests.

## Business rules
New (Draft): BR-DATE-01…06 (see `business-rules.md`). Existing: BR-REM-02 (Feb 29), BR-GOAL-06 (archived excluded).

## Acceptance criteria
- [x] **AC1** — Given a person, when the user adds a birthday 14 March 1996, then the profile lists it and the
  Upcoming tab shows it when it is within 60 days. (BR-DATE-01)
- [x] **AC2** — Given a birthday without a year (14 March), then it is stored as `--03-14`, shown without age, and
  still appears in Upcoming. (BR-DATE-01, BR-DATE-04)
- [x] **AC3** — Given a person who already has a birthday, then "Birthday" is not offered again when adding a date.
  (BR-DATE-02)
- [x] **AC4** — Given today is 1 March 2027 and a birthday on 14 March 1996, then it shows "in 13 days · turns 31";
  on 14 March it shows under **Today**. (BR-DATE-03, BR-DATE-04)
- [x] **AC5** — Given a yearly date on 29 February, then in non-leap years it is shown on 28 February. (BR-REM-02)
- [x] **AC6** — Given a one-off custom date ("Exam") in the past, then it is not in Upcoming and the profile shows it
  as past. (BR-DATE-03)
- [x] **AC7** — Given dates of several people, then Upcoming lists only the next 60 days, sorted by date then name,
  grouped Today / This week / Later. (BR-DATE-05)
- [x] **AC8** — Archived and deleted people's dates are not in Upcoming. (BR-DATE-05)
- [x] **AC9** — Given the profile, then the next date within 60 days is highlighted under the name.
- [x] **AC10** — Editing or deleting a date updates the profile and Upcoming immediately; delete offers Undo.
- [x] **AC11** — The bottom navigation shows People · Upcoming · Settings.
- [x] **AC12** — Dates and countdowns are formatted for the app language and use the injected clock (tests pin "today").
- [x] **AC13** — New screens meet ADR-0013 in light/dark and at 200% text; "Today" is not shown by color alone.

## Test plan
- Unit (pure, clock pinned): next occurrence (yearly, one-off, Feb 29 in leap and non-leap years, year boundary
  Dec→Jan), age / years-together, 60-day window, grouping Today / This week / Later, sorting.
- Repository: dates CRUD + soft delete/undo; one birthday per person; archived/deleted excluded from the upcoming query.
- Widget: date editor, profile section and highlight, Upcoming tab; one test per AC.
- Golden: upcoming row, date row.
- E2E: `e2e/maestro/important_dates.yaml`.
- Manual QA: `docs/qa/F-004.md` (incl. Greek date formats).

## Implementation notes
- Feature `dates/`. Pure date maths in `date_rules.dart` (next occurrence, Feb 29, years, 60-day window = today + 59
  days, grouping); "today" = local calendar day from the injected clock (`todayProvider`).
- Schema v4: `important_dates`; `people.birthday` dropped with a table rebuild (`TableMigration`), data test v3→v4.
- Date editor: kind chips, month dropdown, day and optional year as number fields (instead of a platform date picker,
  which can't express "year unknown"). Errors are shown on Save.
- Only custom dates can be one-off; birthday / anniversary / name day always repeat yearly (validation forces it).
- Upcoming rows use a plain row, not `ListTile`: its trailing slot clipped the two-line date at 200% text.
- Tapping an Upcoming row opens the person page on top of Upcoming; Back returns to Upcoming (owner, 2026-12-06).
- Goldens: testing-strategy limits goldens to design-system components, so the Upcoming/date rows are covered by
  widget tests instead.

## Decisions (owner, 2026-11-23)
- Upcoming tab ships in M2 (dates now; follow-ups join in M4).
- Name days: manual now; automatic Greek name-day calendar later.
