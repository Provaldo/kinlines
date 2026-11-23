# F-007 — Reminders (local notifications)

- **Status:** Draft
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
  dates **on the day**; follow-ups on their day (if "Remind me" is on). Per date, the user can change this in the date
  editor: Off / On the day / 1 week before + on the day.
- **Settings → Reminders:** master switch, reminder time, and the notification permission state ("Notifications are
  off in system settings" + button to open them).
- **Permission** asked in context the first time something with a reminder is saved (not on first launch).
- **Lock screen** (decided): content is hidden when locked ("Circles · 1 reminder"); unlocked it shows
  "Maria's birthday today", "Maria's birthday in 1 week", "Follow up with Nikos today". Never notes, facts or topics.
- **Tap** opens that person's page.
- Several reminders at the same time are grouped ("3 reminders today").

**Out (later):**
- Quiet hours, per-circle reminder rules (goals, M5), snooze.
- iOS critical alerts, sounds per type.

## UX
- **Settings → Reminders** (`screen-reminder-settings`): "Reminders" switch, "Daily reminder time" (time picker),
  status row when the OS permission is denied.
- **Date editor** (F-004): new "Remind me" choice (Off · On the day · 1 week before + on the day), default by kind.
- **Permission explainer** (before the OS dialog): "Circles can remind you of birthdays and follow-ups. Reminders stay
  on your phone." Buttons Allow / Not now.

## Data
- `ImportantDate.reminder_offsets_days` (exists since v4): `[7, 0]`, `[0]` or `[]`.
- `FollowUp.notify` (F-006).
- **New:** `app_settings` key-value table (ADR-0015): `reminders_enabled`, `reminder_time` (HH:MM).
- Schema v6 together with F-006.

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
- [ ] **AC5** — Notification text contains only the display name and the event type; never notes, facts or topics; the
  lock-screen version is "Circles · N reminder(s)". (BR-REM-03)
- [ ] **AC6** — Tapping a notification opens the person's page.
- [ ] **AC7** — The permission explainer appears the first time a reminder-worthy item is saved; "Not now" doesn't ask
  again until the user enables reminders in Settings. Denied permission → the app works and Settings explains it.
- [ ] **AC8** — Turning the master switch off cancels all scheduled reminders; on re-schedules them.
- [ ] **AC9** — 29 February dates remind on 28 February in non-leap years. (BR-REM-02)
- [ ] **AC10** — New screens meet ADR-0013 (light/dark, 200% text, Greek). Notification texts are localized.

## Test plan
- Unit (pure, clock pinned): `remindersFor(dates, followUps, settings, now)` → exact list (times, texts, ids); window and
  cap; defaults by kind; Feb 29; DST change days (scheduled in the local time zone).
- Service: `ReminderSync` against a fake `NotificationService` (re-sync on changes, cancel when off).
- Widget: Settings → Reminders, permission explainer, date editor "Remind me".
- Device: real Android phone (permission flow, delivery at 09:00, tap opens profile, lock-screen privacy); iOS via
  TestFlight at milestone end. Manual QA: `docs/qa/F-007.md`.

## Decisions (owner, 2026-11-23)
- Defaults: birthdays & anniversaries 1 week before + on the day; others on the day.
- Lock screen: name + type only when unlocked; hidden when locked.
- Follow-ups remind on their day at the daily reminder time.
