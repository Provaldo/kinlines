# F-021 — Upcoming v2: one job per tab, same look, calendar view

- **Status:** Draft (for owner review)
- **Milestone:** M10 (phone polish pass, findings #20 and #30)
- **Personas:** P1, P2
- **Related:** F-004 (Upcoming), F-006 (follow-ups, BR-FU-03, BR-FU-06), F-009 (Reach out), ADR-0013;
  changes BR-FU-03; new BR-UP-01..03 (Draft)

## Problem / user story
- The same reconnect shows on two tabs in two styles (Reach out card vs Upcoming row), and it isn't clear why both
  tabs exist (owner, 2026-12-03).
- The owner wants to see what's coming in a **month calendar** too, with dots on busy days.

As P1, I want Reach out to be "today" and Upcoming to be "what's coming", with people looking the same on both, and a
calendar to see my month at a glance.

## Scope
**In:**
- **One job per tab** (owner decision 2026-12-03):
  - **Reach out** = today: everything due today or waiting (dates today, reconnects due or waiting, goals, this
    week's plan). Unchanged.
  - **Upcoming** = from **tomorrow** on: its Overdue (Waiting) and Today groups go away (they live on Reach out).
    Groups: This week (tomorrow … day 6) / Later (… 60 days).
- **Same look:** Upcoming rows use the Reach out card's header: avatar in the circle colour, name, circle, the
  reason line ("Birthday · turns 30", "Reconnect · ask about the exam") and the day on the right. A ⋮ menu with:
  **Αναβολή** (reconnects), **Edit** (opens the date or reconnect sheet), **Open profile**. No contact buttons:
  nothing is due yet. A person with several items on the same day gets one row with each reason on its own line,
  like Reach out.
- **Calendar view:** a toggle in the app bar switches List ↔ Month (remembered on the phone).
  - Month grid (Monday first in Greek, locale-dependent), swipe or arrows for the previous / next month, a "Today"
    button.
  - Each day with items shows **one dot per item, coloured by kind**: reconnects, birthdays, name days, other dates
    (anniversaries + custom). Up to 3 dots, then "3+". *(Open question 1: "3+" or "+N".)*
  - **Tap a day** → its items appear under the grid in the same rows as the list. Today is ringed; the picked day is
    filled.
  - It shows **everything Upcoming has**, and today too (a calendar without today is odd); waiting reconnects aren't
    shown (they're in Reach out). Later months work beyond 60 days: yearly dates repeat, reconnects show on their
    day.
- Built in-house (a grid of days), no calendar package.

**Out:** week view; drag-to-reschedule on the calendar; showing past interactions on the calendar (later?).

## UX
- Toggle `btn-upcoming-view` (icon: calendar / list, tooltip "Calendar" / "List").
- Calendar `upcoming-calendar`, month title + `btn-month-prev`, `btn-month-next`, `btn-month-today`; day cells
  `day-YYYY-MM-DD`; the picked day's list `upcoming-day-list`.
- Dot colours come from new tokens `kindReconnect`, `kindBirthday`, `kindNameDay`, `kindOtherDate` (light + dark,
  checked for contrast against the surface). A legend under the grid names them, so colour is never the only cue;
  TalkBack reads a day as "Friday 12 December: 1 birthday, 2 reconnects".
- Rows: `upcoming-<personId>-<day>` with ⋮ `upcoming-menu-<personId>-<day>`.

## Data
None. Reads dates, follow-ups, people and circles as today.

## Business rules (Draft)
- **BR-UP-01** (changes BR-FU-03): Upcoming lists open reconnects and dates from **tomorrow** up to day 59, grouped This
  week / Later, one row per person per day; on a day, reconnects before dates, then by name. Today and waiting items
  are only on Reach out.
- **BR-UP-02**: The calendar shows, for any month, each day's dates (yearly repeats) and open reconnects, from today on;
  one dot per item by kind, at most 3, then "3+".
- **BR-UP-03**: Dot kinds: reconnect, birthday, name day, other (anniversary, custom).

## Acceptance criteria
- [ ] **AC1** — A reconnect due today or waiting shows on Reach out and not on Upcoming; one due tomorrow shows on
  Upcoming. (BR-UP-01)
- [ ] **AC2** — Upcoming rows show the same header as Reach out cards; ⋮ offers Αναβολή for reconnects, Edit and Open
  profile. (BR-UP-01)
- [ ] **AC3** — The toggle switches to the calendar and back; the choice is remembered after a restart.
- [ ] **AC4** — A day with a birthday and 3 reconnects shows 3 dots then "3+"; tapping it lists all 4. (BR-UP-02/03)
- [ ] **AC5** — Next month shows next month's yearly dates and reconnects; Today returns to this month.
- [ ] **AC6** — ADR-0013: TalkBack reads each day's items by kind, 200% text, light/dark, Greek.

## Test plan
- Unit: the from-tomorrow agenda, grouping one row per person per day, calendar items per day (yearly dates across
  months, Feb 29), dot capping.
- Widget: toggle + remember, month navigation, tap a day, ⋮ actions; a11y + 200%; goldens for the grid (CI).

## Open questions (owner)
1. "3+" (as you said) or "+2" (how many more)? Proposed: "3+" as you asked.
2. Should the calendar also show waiting reconnects on their original day (proposed: no, they're on Reach out)?
