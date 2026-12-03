# F-020 — Turn a circle off, pause a circle

- **Status:** Draft (for owner review)
- **Milestone:** M10 (phone polish pass, finding #17)
- **Personas:** P1 (a circle that matters less for a while, e.g. "Work" while on leave), P2
- **Related:** F-002 (circles), F-007 (reminders), F-008 (goals), F-009 (Reach out), BR-CIRCLE-01, BR-GOAL-02,
  BR-REM-06; new BR-CIRCLE-08..10 (Draft)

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
    person keeps working (BR-GOAL-02). *(Open question 1.)*
  - Turning it back on restores everything as it was: the circle, its people, its goal.
  - Settings → Circles lists off circles at the bottom under "Turned off", greyed, with a "Turn on" action.
  - At least one circle stays on (like BR-CIRCLE-04).
- **Pause / resume** (Settings → Circles, a circle's menu; also a switch at the top of the circle's goal):
  - Pause asks "Until when?" with: 1 week · 2 weeks · 1 month · Until I resume. A paused circle resumes by itself on
    that day (at the start of the day).
  - While paused, for the circle's people: no contact goal status (they leave Reach out's goal sections; their
    profile shows "Paused until 15 Jan"), **no date reminders and no reconnect reminders**. Dates and reconnects still
    show in Upcoming and on the profile, so nothing is lost.
  - Person-level goals of people in a paused circle are paused too. *(Open question 2.)*
  - Today's birthdays etc. still appear in Reach out (it's a list, not a notification). *(Open question 3.)*
  - The circle shows a "Paused" badge (icon + text) in Settings → Circles and on the People chip.
  - Resuming early: the same menu → Resume.
- Backup includes both states.

**Out:** pausing a single person (later, if asked); scheduling a future pause; turning a circle off on a timer.

## UX
- Settings → Circles: each row gets ⋮ with **Pause…** / **Resume**, **Turn off** / **Turn on**, Rename, Delete.
  Ids: `circle-menu-<id>`, `circle-pause-<id>`, `circle-resume-<id>`, `circle-off-<id>`, `circle-on-<id>`.
- Pause sheet `sheet-circle-pause`: `pause-1w`, `pause-2w`, `pause-1m`, `pause-open`.
- Turn off asks once: "Turn off Work? Its 12 people will show without a circle until you turn it on again. Their
  reminders keep working." (`btn-circle-off-confirm`).
- Badges: "Paused" with a pause icon; off circles are only listed in Settings → Circles.

## Data
`circles` gets (schema v15):
- `off_at?` (timestamp; NULL = on),
- `paused_until?` (local day `YYYY-MM-DD`; NULL = not paused; a far-future sentinel is **not** used: "until I
  resume" is `paused_open = 1`),
- `paused_open` (bool, default 0).
People keep their `circle_id` (BR-CIRCLE-01 stays true in storage; only the display changes).

## Business rules (Draft)
- **BR-CIRCLE-08**: An off circle is hidden from every circle list and picker except Settings → Circles; its people
  show without a circle and its goal doesn't apply; date reminders and reconnects are unchanged. Turning it on
  restores all of it. At least one circle stays on.
- **BR-CIRCLE-09**: A circle is paused while `paused_open` or today < `paused_until`. While paused, its people get
  no goal status and no reminders (dates or reconnects); everything still shows in Upcoming and on profiles.
- **BR-CIRCLE-10**: Pause and off are independent; an off circle's pause still counts down.

## Acceptance criteria
- [ ] **AC1** — Turn off a circle → it disappears from People chips, pickers, Contact goals and the weekly plan; its
  people show "No circle"; their date reminders are still scheduled. (BR-CIRCLE-08)
- [ ] **AC2** — Turn it on → the circle, its people and its goal are back as before. (BR-CIRCLE-08)
- [ ] **AC3** — The last circle that's on can't be turned off. (BR-CIRCLE-08)
- [ ] **AC4** — Pause for 1 week → the circle's people leave Reach out's goal sections, no reminders are scheduled for
  them, the circle shows "Paused"; on day 8 everything is back without doing anything. (BR-CIRCLE-09)
- [ ] **AC5** — Pause "until I resume" → Resume brings everything back at once. (BR-CIRCLE-09)
- [ ] **AC6** — Migration v14 → v15 keeps every circle on and not paused.
- [ ] **AC7** — ADR-0013 (TalkBack, 200% text, light/dark, Greek); "Paused" is never shown by colour alone.

## Test plan
- Unit: goal status and the reminder plan with off / paused circles, pause end day, at-least-one-on.
- Repository + migration v14 → v15 data test. Widget: Settings → Circles menu, pause sheet, People chips, profile badge.

## Open questions (owner)
1. When a circle is off, should its goal **stop** (proposed: yes, its people have no circle) or keep running quietly?
2. When a circle is paused, are goals set just for one of its people paused too (proposed: yes)?
3. While paused, should today's birthday still appear in Reach out (proposed: yes, only notifications stop)?
