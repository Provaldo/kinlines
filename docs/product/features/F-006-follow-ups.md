# F-006 — Follow-ups

- **Status:** Done (2026-11-23)
- **Milestone:** M4
- **Personas:** P1 ("next time ask about her exam"), P2 (check back after a meeting)
- **Related:** ADR-0003, ADR-0015, BR-FU-*, BR-REM-04, F-004 (Upcoming), F-005 (interactions), F-007 (reminders)

## Problem / user story
As P1, after a conversation I want to plan when to get back in touch and note what to ask about, so that I follow
through and the next conversation picks up the thread.

## Scope
**In:**
- A follow-up on a person: **day** (Today / Tomorrow / In a week / pick a date), optional **topics** ("ask about the
  exam results"), and **Remind me**: Circle default (pre-selected) · On · Off (the reminder itself is F-007; circle
  rules decide the default, BR-REM-06).
- Add from the person page ("Add follow-up"), from the log sheet after saving an interaction ("Add follow-up?"), and
  from the People tab's + menu (Add person / Log interaction / **Add follow-up**, with the person picker).
- Person page: an "Open follow-ups" block at the top (due first), with Done / Edit / Dismiss.
- **Upcoming tab** shows follow-ups next to dates: overdue ones at the very top ("Overdue"), then by day
  (Today / This week / Later), within the same 60-day window.
- **Completing on contact** (BR-REM-04): when the user logs an interaction with someone who has follow-ups due today
  or earlier, a dialog asks "Mark N follow-ups as done?" (Yes / Not now). Yes stores which interaction completed them.
- Done / dismissed follow-ups disappear from lists; Undo right after.
- **Reschedule** (phone polish #12, 2026-12-03): move a follow-up in one step (BR-FU-06) from the profile card's menu,
  a Reach out card and an Upcoming row.

**Out (later):**
- Recurring follow-ups (goals in M5 cover cadence).
- Follow-up history screen.

## UX
- **Follow-up sheet:** quick day chips (Today, Tomorrow, In a week, Pick a date… → date picker, no past days), topics
  (multi-line, optional), "Remind me" chips (Circle default · On · Off). Save `btn-save-follow-up`.
- **On the profile:** a card per open follow-up: day ("Today", "Tomorrow", "Fri 14 Mar", "Overdue · 3 days"), topics,
  buttons Done (`btn-follow-up-done`) and a menu (Edit, Dismiss). Overdue shows an icon + the word "Overdue" (not
  color alone).
- **Reschedule sheet** (`sheet-reschedule`): title "Reschedule to…", then one row per option with its day
  (`reschedule-tomorrow`, `reschedule-weekend`, `reschedule-next-week`, `reschedule-pick`). Choosing one saves at once,
  closes, and shows "Moved to Fri, Dec 5" with Undo. Opened from the profile card menu (Reschedule), a Reach out card's ⋮
  with a reconnect (`btn-reach-out-reschedule-<personId>`, the earliest one) and an Upcoming reconnect row
  (⋮ `upcoming-reschedule-<followUpId>`, F-021).
- **After logging:** the log sheet's success leads to the BR-REM-04 dialog (if any due), then a small "Add follow-up?"
  snackbar action.

## Data
- `FollowUp` (data-model.md): `id`, `person_id`, **`due_date`** (local day `YYYY-MM-DD`; **change proposed:** a day,
  not a timestamp, decided), `topics?`, `status` (open | done | dismissed), `completed_by_interaction_id?`,
  `notify` (Yes / No, default Yes; changed 2026-12-03, BR-REM-06), timestamps.
- Schema v6: `follow_ups` (F-007 adds its settings tables in v7).

## Business rules
New (Draft): BR-FU-01…05. Existing: BR-REM-04 (completing on contact), BR-DATA-01.

## Acceptance criteria
- [x] **AC1** — Given a person page, when the user adds a follow-up for "In a week" with topics, then it shows in the
  profile's open follow-ups and in Upcoming on that day. (BR-FU-01)
- [x] **AC2** — The day can't be in the past; topics are optional and trimmed. (BR-FU-01)
- [x] **AC3** — Given a follow-up whose day has passed and is still open, then it shows as "Overdue · N days" (icon +
  text) at the top of Upcoming and of the profile. (BR-FU-02, BR-FU-03)
- [x] **AC4** — Done / Dismiss remove it from the profile and Upcoming, with Undo. (BR-FU-04)
- [x] **AC5** — Given open follow-ups due today or earlier, when the user logs an interaction with that person, then
  "Mark N follow-ups as done?" appears; Yes completes them and links the interaction; Not now leaves them open.
  Follow-ups due later are not included. (BR-REM-04)
- [x] **AC6** — After saving an interaction, the user can add a follow-up in one tap from the snackbar.
- [x] **AC7** — + menu → Add follow-up → pick a person → sheet → saved for that person.
- [x] **AC8** — Upcoming orders: Overdue (oldest first), then Today, This week, Later; within a day, follow-ups before
  dates, then by name. Archived/deleted people excluded. (BR-FU-03)
- [x] **AC9** — Topics never appear in notifications or logs. (BR-REM-03)
- [x] **AC10** — New screens meet ADR-0013 (light/dark, 200% text, overdue not by color alone, Greek).
- [x] **AC11** — Given an open follow-up, when the user picks Reschedule → Tomorrow / This weekend / Next week, then it
  moves to that day, keeps its topics, time and Remind me, stops being overdue, and Undo puts it back. (BR-FU-06)
- [x] **AC12** — Reschedule → Pick a day → a day (today or later) → an optional time saves both. (BR-FU-06)
- [x] **AC13** — Reschedule is available on the profile card, on Reach out cards with a reconnect and on Upcoming
  reconnect rows. (BR-FU-06)

## Test plan
- Unit (clock pinned): validation, overdue days, Upcoming merge/order with dates, which follow-ups BR-REM-04 offers.
- Repository: CRUD, status changes + undo, completed_by link, v5→v6 migration with data.
- Widget: sheet (quick days), profile block, Upcoming merge, BR-REM-04 dialog, snackbar action, + menu.
- E2E: `e2e/maestro/follow_up.yaml`. Manual QA: `docs/qa/F-006.md`.

## Implementation notes
- Feature `follow_ups/`; schema v6 with a v5→v6 data migration test. `due_date` is stored as `YYYY-MM-DD`.
- The Upcoming tab moved to its own feature `upcoming/`, which merges dates (F-004) and follow-ups via the pure
  `agenda()` function (BR-FU-03).
- BR-REM-04 runs inside the log sheet right after saving (dialog over the sheet), then the caller shows
  "Interaction logged · Add follow-up". The snackbar action opens the sheet through the root navigator
  (`rootNavigatorKeyProvider`), so it still works after the person picker has closed.
- "Remind me" is stored now (`notify`: null = circle default); the reminders themselves arrive with F-007.

## Decisions (owner, 2026-11-23)
- A follow-up is a **day**; its reminder comes at the daily reminder time (F-007).
