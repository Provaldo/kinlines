# F-007 — Reminders (local notifications)

- **Status:** Done (2026-11-23)
- **Milestone:** M4
- **Personas:** P3 (never miss a birthday), P1 (follow through on follow-ups)
- **Related:** ADR-0015, BR-REM-01…05, BR-DATE-03, F-004, F-006

## Problem / user story
As P3, I want my phone to remind me of birthdays and follow-ups at a time that suits me, without anything private
showing on my lock screen.

## Scope
**In:**
- Local notifications (ADR-0015) for **important dates** and **follow-ups**, at the **daily reminder time** (default
  09:00, set in Settings).
- **Defaults** (decided): birthdays and anniversaries remind **1 week before and on the day**; name days and custom
  dates **on the day**; follow-ups on their day (if "Remind me" is on).
- **Per-circle reminder rules** (owner request): each circle can set, per kind of date (Birthdays · Anniversaries ·
  Name days · Other dates), **Off / On the day / 1 week before + on the day**, and **Follow-ups: On / Off**. Example:
  Business → no birthdays or name days, only other dates; Acquaintances → no follow-up reminders. Untouched circles use
  the app defaults (follow-ups On).
- **Per date**, the date editor's "Remind me" is **Circle default** (pre-selected, shows what the circle says) or an
  explicit Off / On the day / 1 week before + on the day.
- **Precedence** (BR-REM-06): the date's explicit choice → its person's circle rule for that kind → app default.
  Moving a person to another circle changes which circle rule applies.
- **Settings → Reminders:** master switch, reminder time, and the notification permission state ("Notifications are
  off in system settings" + button to open them).
- **Permission** asked in context the first time something with a reminder is saved (not on first launch).
- **Lock screen** (decided): content is hidden when locked ("Kinlines · 1 reminder"); unlocked it shows
  "Maria's birthday today", "Maria's birthday in 1 week", "Follow up with Nikos today". Never notes, facts or topics.
- **Tap** opens that person's page.
- Several reminders at the same time are grouped ("3 reminders today").

**Out (later):**
- Quiet hours, per-circle reminder rules (goals, M5), snooze.
- iOS critical alerts, sounds per type.

## UX
- **Settings → Reminders** (`screen-reminder-settings`): "Reminders" switch, "Daily reminder time" (time picker),
  status row when the OS permission is denied.
- **Settings → Circles → circle menu → Reminders** (`circle-reminders-<circleId>`): a sheet with four date rows
  (Birthdays, Anniversaries, Name days, Other dates), each Off · On the day · 1 week before + on the day, and a
  Follow-ups row (On · Off), pre-set to the app defaults; "Reset to defaults".
- **Date editor** (F-004): new "Remind me" choice: **Circle default (…)** · Off · On the day · 1 week before + on the
  day.
- **Permission explainer** (before the OS dialog): "Kinlines can remind you of birthdays and follow-ups. Reminders stay
  on your phone." Buttons Allow / Not now.

## Data
- `ImportantDate.reminder_offsets_days` (exists since v4): becomes **nullable**: `NULL` = follow the circle rule
  (default); `[]` = Off; `[0]`; `[7, 0]`. Existing rows (`[]`, never set by any UI) are migrated to `NULL`.
- **New:** `circles.reminder_rules` (JSON, nullable = app defaults), e.g.
  `{"birthday": [], "name_day": [], "anniversary": [7, 0], "custom": [0], "follow_up": false}`.
- `FollowUp.notify` becomes **nullable** like dates: `NULL` = circle rule (default), `true` / `false` explicit.
- `FollowUp.notify` (F-006).
- **New:** `app_settings` key-value table (ADR-0015): `reminders_enabled`, `reminder_time` (HH:MM).
- Schema v7 (after F-006's v6): `app_settings`, `circles.reminder_rules`, nullable offsets / notify.

## Business rules
Updated / new (Draft): BR-REM-01 (defaults + reminder time), BR-REM-02 (Feb 29), BR-REM-03 (content), BR-REM-05
(scheduling window and re-sync).

## Acceptance criteria
- [ ] **AC1** — Given a birthday on 14 March with default reminders and reminder time 09:00, then notifications are
  scheduled for 7 March 09:00 ("…'s birthday in 1 week") and 14 March 09:00 ("…'s birthday today"). (BR-REM-01)
- [ ] **AC2** — Name days and custom dates default to "On the day"; follow-ups notify on their day at the reminder
  time when "Remind me" is on. (BR-REM-01)
- [ ] **AC3** — Changing the reminder time, a date, a follow-up, or archiving/deleting a person re-schedules
  everything affected; nothing is scheduled for archived/deleted people, done/dismissed follow-ups, or turned-off
  reminders. (BR-REM-05)
- [ ] **AC4** — Only the next 60 days are scheduled, at most 60 notifications (nearest first); re-synced on app start,
  after changes and at midnight. (BR-REM-05)
- [ ] **AC5** — Notification text contains only the event type and when, never a name (changed 2026-12-01, ISSUE-013),
  notes, facts, topics or labels; the
  lock screen shows only "Kinlines" and hides the text (Android `visibility: private`: "Contents hidden"; iOS:
  previews hidden when locked, the system default). (BR-REM-03)
- [ ] **AC6** — Tapping a notification opens the person's page.
- [ ] **AC7** — The permission explainer appears the first time a reminder-worthy item is saved; "Not now" doesn't ask
  again until the user enables reminders in Settings. Denied permission → the app works and Settings explains it.
- [ ] **AC8** — Turning the master switch off cancels all scheduled reminders; on re-schedules them.
- [ ] **AC9** — 29 February dates remind on 28 February in non-leap years. (BR-REM-02)
- [ ] **AC10** — New screens meet ADR-0013 (light/dark, 200% text, Greek). Notification texts are localized.
- [ ] **AC11** — Given the Business circle set to Birthdays Off and Name days Off, then birthdays and name days of
  Business people are not reminded, while their anniversaries and other dates follow the Business rule. (BR-REM-06)
- [ ] **AC12** — Given a date with an explicit "Remind me" choice, then it wins over its circle's rule; "Circle default"
  follows the circle. Moving the person to another circle re-schedules with the new circle's rule. (BR-REM-06)
- [ ] **AC13** — "Reset to defaults" on a circle restores the app defaults for that circle.
- [ ] **AC14** — ~~Circle rule for follow-ups~~ (removed 2026-12-03): each follow-up's "Remind me" is Yes / No, Yes by
  default; circles keep their date rules only. (BR-REM-06)

## Test plan
- Unit (pure, clock pinned): `remindersFor(dates, followUps, circleRules, settings, now)` → exact list (times, texts,
  ids); window and cap; defaults by kind; precedence date → circle → default; Feb 29; DST change days (local time zone).
- Repository: circle reminder rules read/write; v5→v6 migration turns `reminder_offsets_days = '[]'` into `NULL`.
- Service: `ReminderSync` against a fake `NotificationService` (re-sync on changes, cancel when off).
- Widget: Settings → Reminders, permission explainer, date editor "Remind me".
- Device: real Android phone (permission flow, delivery at 09:00, tap opens profile, lock-screen privacy); iOS via
  TestFlight at milestone end. Manual QA: `docs/qa/F-007.md`.

## Decisions (owner, 2026-11-23)
- Defaults: birthdays & anniversaries 1 week before + on the day; others on the day.
- Lock screen: name + type only when unlocked; hidden when locked.
- Per-circle reminder rules per kind of date **and for follow-ups**, with per-item overrides (precedence: item →
  circle → app default).
- Follow-ups remind on their day at the daily reminder time.

## Change 1 — Custom reminder times (owner request 2026-11-23; Approved)
The first version offered only fixed choices (Off · On the day · 1 week before + on the day). The owner wants
calendar-style reminders.

**Scope**
- Wherever a date's reminders are chosen (the date editor's "Remind me" and each circle's per-kind rows), the choice
  becomes a set of reminders:
  - two quick pills that toggle independently: **On the day** · **1 week before**;
  - **+ Custom**: pick a number **0–9** and a unit **hours · days · weeks · months** "before"; it's added as another
    removable pill ("2 days before ✕"). Up to 5 reminders per date.
  - No pill selected = Off. The date editor keeps **Circle default** (selected until the user changes anything).
- **Hours** (owner decision): dates have no time, so hours count back from **midnight at the start of the day**:
  "2 hours before" = 22:00 the evening before; "0 hours" = 00:00 on the day. The picker explains this under the unit
  chips whenever Hours is selected: "Dates have no time of day, so hours count back from midnight at the start of the
  day. 2 hours before = 10 PM the evening before."
- Days / weeks / months before fire at the daily reminder time on that day. Months go back by calendar month (31 May →
  1 month before = 30 April).
- Follow-ups keep On / Off (owner decision).
- Notification text says when the event is relative to the notification: "today", "tomorrow", "in 3 days",
  "in 1 week", "in 2 months" (BR-REM-03 still applies).

**Data** — schema v8: reminder lists change from day numbers to `{"n": 2, "unit": "day"}` items (unit: hour | day
| week | month), both in `important_dates.reminder_offsets_days` (renamed `reminders`) and in
`circles.reminder_rules`. The migration converts `0` → 0 days, multiples of 7 → weeks, other numbers → days.

**Acceptance criteria**
- [ ] **AC15** — The pills On the day and 1 week before toggle independently; none selected = Off.
- [ ] **AC16** — A custom "3 days before" on a birthday on 14 March fires 11 March at the reminder time; "2 months
  before" fires 14 January; "2 hours before" fires 13 March 22:00.
- [ ] **AC17** — Choosing Hours shows the midnight explanation.
- [ ] **AC18** — Circle rules accept the same set of reminders; precedence is unchanged (BR-REM-06).
- [ ] **AC19** — Upgrading keeps every existing choice (e.g. `[7, 0]` → 1 week before + on the day).
- [ ] **AC20** — At most 5 reminders per date; duplicates aren't added.

