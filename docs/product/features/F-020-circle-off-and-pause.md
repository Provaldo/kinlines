# F-020 — Turn a circle off, pause a circle

- **Status:** In progress (built 2026-12-05; phone check pending)
- **Milestone:** M10 (phone polish pass, finding #17)
- **Personas:** P1 (a circle that matters less for a while, e.g. "Work" while on leave), P2
- **Related:** F-002 (circles), F-007 (reminders), F-008 (goals), F-009 (Reach out), BR-CIRCLE-01, BR-GOAL-02,
  BR-REM-06; BR-CIRCLE-08..10

## Problem / user story
Today a circle can only be deleted. The owner asked for two separate things (2026-12-03):
1. **Turn a circle off**: hide it for now without losing anything. Its people show without a circle, and their
   reminders keep working.
2. **Pause a circle**: keep the circle, but stop its contact goals and reminders for a while (a busy month, holidays).

## Scope
**In:**
- **Turn off / on** (Settings → Circles, a circle's menu):
  - An off circle is hidden everywhere: the People filter chips, circle pickers (person form, import), Contact
    goals, circle reminders, the weekly plan.
  - Its people stay in the app and show **without a circle** ("No circle"). They can be moved to another circle as
    usual, which takes them out of the off circle for good.
  - **Reminders keep working:** dates keep the rules they had (the off circle's rules still apply behind the scenes),
    and reconnects keep their own Yes / No.
  - **Contact goals:** the off circle's goal no longer applies (its people have no circle); a goal set just for a
    person keeps working (BR-GOAL-02).
  - Turning it back on restores everything as it was: the circle, its people, its goal.
  - Settings → Circles lists off circles at the bottom under "Turned off", greyed, with a "Turn on" action.
  - At least one circle stays on (like BR-CIRCLE-04).
- **Pause / resume** (Settings → Circles, a circle's menu; also a switch at the top of the circle's goal):
  - No timeframe (owner, 2026-12-03): Pause holds until the user resumes it.
  - While paused, for the circle's people: no contact goal status (they leave Reach out's goal sections; the profile
    shows "Paused"), goals set just for one of them are paused too, and **no notifications** (date reminders,
    reconnect reminders). Dates and reconnects still show on Reach out on their day, in Upcoming and on the profile,
    so nothing is lost.
  - The circle shows a "Paused" badge (icon + text) in Settings → Circles and on the People chip.
  - Resume brings everything back at once; goal status counts from the last contact as usual.
- Backup includes both states.

**Out:** pausing a single person (later, if asked); pausing until a date; turning a circle off on a timer.

## UX
- Settings → Circles: each row's ⋮ adds **Pause goals and reminders** / **Resume** and **Turn off** / **Turn on**
  (next to Rename, Colour, Reminders, Move, Delete). Ids: `circle-menu-<id>`, `circle-pause-<id>`,
  `circle-resume-<id>`, `circle-off-<id>`, `circle-on-<id>`; off circles under `section-circles-off`; a paused row
  shows `circle-paused-<id>`. Pause and Turn off say so in a snackbar with Undo.
- Turn off asks once: "Turn off Work? Its 12 people will show without a circle until you turn it on again. Their
  reminders keep working." (`btn-circle-off-confirm`).
- Badges: "Paused" with a pause icon; off circles are only listed in Settings → Circles.

## Data
`circles` gets (schema v15):
- `off_at?` (timestamp; NULL = on),
- `paused_at?` (timestamp; NULL = not paused).
People keep their `circle_id` (BR-CIRCLE-01 stays true in storage; only the display changes).

## Business rules (Approved, owner 2026-12-03)
- **BR-CIRCLE-08**: An off circle is hidden from every circle list and picker except Settings → Circles; its people
  show without a circle and its goal doesn't apply; date reminders and reconnects are unchanged. Turning it on
  restores all of it. At least one circle stays on.
- **BR-CIRCLE-09**: A circle is paused while `paused_at` is set, until the user resumes it. While paused, its people
  (and their own goals) get no goal status and no notifications (dates or reconnects); everything still shows on Reach
  out on its day, in Upcoming and on profiles.
- **BR-CIRCLE-10**: Pause and off are independent and can both be set.

## Acceptance criteria
- [x] **AC1** — Turn off a circle → it disappears from People chips, pickers, Contact goals and the weekly plan; its
  people show "No circle"; their date reminders are still scheduled. (BR-CIRCLE-08)
- [x] **AC2** — Turn it on → the circle, its people and its goal are back as before. (BR-CIRCLE-08)
- [x] **AC3** — The last circle that's on can't be turned off. (BR-CIRCLE-08)
- [x] **AC4** — Pause → the circle's people (and their own goals) leave Reach out's goal sections, no reminders are
  scheduled for them, the circle shows "Paused"; a birthday today still shows on Reach out. (BR-CIRCLE-09)
- [x] **AC5** — Resume brings everything back at once. (BR-CIRCLE-09)
- [x] **AC6** — Migration v14 → v15 keeps every circle on and not paused.
- [x] **AC7** — ADR-0013 (TalkBack, 200% text, light/dark, Greek); "Paused" is never shown by colour alone.

## Test plan
- Unit: goal status and the reminder plan with off / paused circles, pause end day, at-least-one-on.
- Repository + migration v14 → v15 data test. Widget: Settings → Circles menu, pause sheet, People chips, profile badge.

## Decisions (owner, 2026-12-03)
- An off circle's goal stops (its people have no circle); goals set just for a person keep working.
- Pause has no timeframe; it pauses people's own goals too; dates still show on Reach out, only notifications stop.

## Implementation notes
- `circlesProvider` lists only circles that are on (so pickers, chips, Contact goals, Reach out and Upcoming never see
  an off one); `allCirclesProvider` (Settings → Circles) has them all; `circleStatesProvider` (off / paused ids) feeds
  `goalStatusOf` and the reminder sync, which drops people of paused circles before planning (BR-CIRCLE-09).
- "Paused" is text everywhere (badge with icon, "Friends · paused" chip, the profile goal row), never colour alone.
- The pause switch "at the top of the circle's goal" isn't built: Contact goals shows "Paused" next to the goal and the
  pause lives in the circle's ⋮ menu, one place to look for it.
- The goal / summary / reminder-sync providers now watch everything before their first await (a dependency changing
  mid-way disposed the ref).
