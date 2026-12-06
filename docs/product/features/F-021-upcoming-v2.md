# F-021 — Upcoming v2: "act now" vs "plan ahead", same look, calendar first

- **Status:** In progress (built 2026-12-03; phone check pending)
- **Milestone:** M10 (phone polish pass, findings #20 and #30)
- **Personas:** P1, P2
- **Related:** F-004 (Upcoming), F-006 (follow-ups, BR-FU-03, BR-FU-06), F-009 (Reach out), F-016 (weekly planning),
  ADR-0013; changes BR-FU-03, BR-REACH-01/03, BR-PLAN-05; new BR-UP-01..04 (Draft)

## Problem / user story
- The same reconnect shows on two tabs in two styles, and it isn't clear why both tabs exist (owner, 2026-12-03).
- Reach out also holds things about the future ("Plan your week", This week, the "+" to add a reconnect), so the
  boundary between the tabs is blurry.
- The Upcoming icon is a calendar, so people expect a calendar there.

As P1, I want one tab to tell me **who to contact now** and the other to show **my plans**, so I always know where to
look.

## The boundary (owner + proposal, 2026-12-03)

| | **Reach out — act now** | **Upcoming — plan ahead** |
|---|---|---|
| Question it answers | Who should I get in touch with today? | What's coming, and what do I want to plan? |
| Shows | Dates **today**; reconnects due **today or waiting** (planned ones too, on their day); contact goals overdue, due today or coming up | A **month calendar** (default) and a list: dates and reconnects by day |
| Actions | Call / message (preferred ways), Log, ⋮ Αναβολή, other ways | **+ Add a reconnect**, **Plan your week**, ⋮ Αναβολή, Edit |
| Moves out | "Plan your week" link, the This week section, the "+" button → Upcoming | — |

On the planning day only, Reach out keeps a **one-line nudge** "It's your planning day · Plan your week →" (with ✕),
because that's the tab people open first; the planner itself lives on Upcoming.

## Scope
**In:**
- **Reach out (changes F-009 / F-016):** the This week section, the pinned "Plan your week" link and the "+" go away.
  Planned reconnects appear on Reach out on their own day, like any reconnect. The planning-day card becomes the slim
  nudge above (same conditions as BR-PLAN-05: planning day, no plan saved yet, not dismissed).
- **Upcoming opens on the calendar** (owner): month grid, today ringed and selected, the selected day's items below.
  - Monday first (locale-dependent), swipe or arrows for the previous / next month, a "Today" button.
  - **One dot per item, coloured by kind**: reconnects, birthdays, name days, other dates (anniversaries + custom).
    Up to 3 dots, then "3+". A legend under the grid names the colours.
  - Tap a day → its items under the grid. Any month works: yearly dates repeat, reconnects show on their day.
  - Waiting reconnects are not shown on past days (they're on Reach out).
- **List view** (toggle in the app bar, remembered on the phone): from **tomorrow**, grouped This week / Later (60
  days), with planned reconnects marked "Planned" (icon + text).
- **Plan your week** button pinned at the top of Upcoming (both views) while weekly planning is on; the notification and
  Settings still open the planner directly.
- **+ Add a reconnect** floating button on Upcoming (person picker → reconnect sheet). From the calendar, it starts on the
  selected day.
- **Same look:** Upcoming rows use the Reach out card header (avatar in the circle colour, name, circle, the reason line)
  with the day on the right and ⋮: **Αναβολή** (reconnects), **Edit**, **Open profile**. No contact buttons. One row per
  person per day, each reason on its own line.
- Built in-house (a grid of days), no calendar package.

**Out:** week view; drag-to-reschedule on the calendar; past interactions on the calendar.

## UX
- Toggle `btn-upcoming-view` (calendar ↔ list, tooltip "List" / "Calendar"); `btn-upcoming-plan`; FAB `btn-upcoming-add`.
- Calendar `upcoming-calendar`: `btn-month-prev`, `btn-month-next`, `btn-month-today`, day cells `day-YYYY-MM-DD`, the
  selected day's list `upcoming-day-list`.
- Reach out nudge `reach-out-plan-nudge` (`btn-plan-nudge-open`, `btn-plan-nudge-dismiss`).
- Dot colours: new tokens `kindReconnect`, `kindBirthday`, `kindNameDay`, `kindOtherDate` (light + dark, contrast
  checked). TalkBack reads a day as "Friday 12 December: 1 birthday, 2 reconnects".
- Rows: `upcoming-<personId>-<day>` with ⋮ `upcoming-menu-<personId>-<day>`.

## Data
One app setting: `upcoming_view` (`calendar` | `list`, default `calendar`). Nothing else.

## Business rules (Approved, owner 2026-12-03)
- **BR-UP-01** (changes BR-FU-03): the Upcoming list shows open reconnects and dates from **tomorrow** up to day 59,
  grouped This week / Later, one row per person per day; on a day, reconnects before dates, then by name.
- **BR-UP-02**: the calendar shows, for any month, each day's dates (yearly repeats) and open reconnects from today on;
  one dot per item by kind, at most 3, then "3+". It opens on this month with today selected.
- **BR-UP-03**: dot kinds: reconnect, birthday, name day, other (anniversary, custom).
- **BR-UP-04** (changes BR-REACH-01/03, BR-PLAN-05): Reach out has no This week section; planned reconnects show on
  their day like other reconnects. On the planning day (BR-PLAN-05 conditions) Reach out shows a one-line nudge to the
  planner instead of the card; "Plan your week" and "+ Add a reconnect" live on Upcoming.

## Acceptance criteria
- [x] **AC1** — Upcoming opens on the calendar for this month with today selected; the toggle switches to the list and
  the choice is remembered after a restart. (BR-UP-02)
- [x] **AC2** — A day with a birthday and 3 reconnects shows 3 dots then "3+"; tapping it lists all 4. (BR-UP-02/03)
- [x] **AC3** — Next month shows next month's yearly dates and reconnects; Today returns to this month.
- [x] **AC4** — A reconnect due today or waiting shows on Reach out and not in the Upcoming list; one due tomorrow shows
  in the list. (BR-UP-01)
- [x] **AC5** — Reach out has no This week section, no "+" and no plan link; a reconnect planned for Thursday shows on
  Reach out on Thursday. (BR-UP-04)
- [x] **AC6** — On the planning day with no plan saved, Reach out shows the nudge; it opens the planner; ✕ hides it for
  that week. (BR-UP-04)
- [x] **AC7** — Upcoming has "Plan your week" (while planning is on) and "+"; "+" from a selected calendar day starts the
  reconnect on that day.
- [x] **AC8** — Upcoming rows look like Reach out card headers; ⋮ offers Αναβολή (reconnects), Edit, Open profile.
- [x] **AC9** — ADR-0013: TalkBack reads each day's items by kind, 200% text, light/dark, Greek.

## Test plan
- Unit: the from-tomorrow agenda, one row per person per day, calendar items per day (yearly dates across months,
  Feb 29), dot capping, Reach out without This week.
- Widget: default calendar + remembered toggle, month navigation, tap a day, ⋮ actions, nudge, "+" with a day;
  a11y + 200%; goldens for the grid (CI).

## Decisions (owner, 2026-12-03)
- One job per tab; same row look; the calendar is the default view; "3+"; no waiting reconnects on past days.
- "Plan your week" and "+ Add a reconnect" move to Upcoming (owner's suggestion; the planning-day nudge on Reach out is
  the proposal for keeping the Sunday ritual visible).

## Implementation notes
- Pure domain in `upcoming/domain/upcoming.dart` (`agendaRows`, `calendarMonth`, `dotKindOf`); `agenda()` in
  `follow_up_rules.dart` now starts tomorrow (BR-UP-01). Reach out's `reachOut()` lost the planned / This week inputs.
- `PersonRowHeader` / `PersonReasonLine` (people/presentation) are the shared card top for Reach out and Upcoming.
- The weekly plan and "+" routes moved under `/upcoming` (`/upcoming/plan`, `/upcoming/add?day=YYYY-MM-DD`); the
  notification still opens the planner by name.
- The calendar's month header stays pinned while the days and the day list scroll.
- `upcoming_view` app setting (data-model.md). The tour's Upcoming step spotlights the whole view until tour v2.

## Change 1 (owner, phone check 2026-12-05)
- **Today's ring** on the calendar had no room around the number: day numbers sit in a fixed circle
  (`AppSizes.calendarDay`, 36), centred, scaled down at large text instead of growing.
- **"+" asks what to add** (calendar and list): a sheet `sheet-upcoming-add` titled "What would you like to add?" (with
  the selected day under it on the calendar) and rows `add-reconnect`, `add-birthday`, `add-name-day`,
  `add-anniversary`, `add-other`. Then the person picker ("Who is it for?" for dates) and the matching sheet:
  - Reconnect: the reconnect sheet on the selected day (list: "In a week", as before).
  - A date: the date sheet with that kind chosen and, from the calendar, the selected day and month filled in; the
    year stays empty (it's the birth / start year, unknown), except for "Another important date", which gets the
    year too. Someone who already has a birthday gets the usual "already has a birthday" message on save
    (BR-DATE-02).
  - Saved → back on Upcoming with "Reconnect added" / "Date added".
- [x] **AC10** — "+" on 19 March → Birthday → Ann → the date sheet shows Birthday, 19 / March, no year; Save adds it and
  the 19th gets a rose dot.
- [x] **AC11** — "+" → Reconnect → Ann → the reconnect is on the selected day (as AC7).

## Change 2 (owner, phone check 2026-12-06)
- **No calendar flash:** with the list chosen, Upcoming draws nothing until the saved view is read, then the list. The
  calendar never shows first after a cold start.
- **Back returns to Upcoming:** a row (or ⋮ → Open profile) opens the person page on top of Upcoming, not in the
  People tab; Back comes back to Upcoming. Same for Reach out cards.
- **Busy days:** more than 3 items → only "3+", no dots, in the colour of the day's most frequent kind (BR-UP-02).
- [x] **AC12** — List chosen, app restarted, Upcoming → the list, no calendar frame first.
- [x] **AC13** — Upcoming row → person → Back → Upcoming; the People tab is unchanged.
- [x] **AC14** — 3 reconnects and a birthday on the 19th → "3+" in the reconnect colour, no dots.

## Change 3 (owner, phone check 2026-12-06)
- **Remove a reconnect:** Upcoming's ⋮ has **Remove** (Undo right after), the same as the profile's. "Dismiss" is now
  called Remove everywhere (BR-FU-04).
- **"Who is it for?"** (the person picker, for reconnects, dates and logging): the People circle chips under the search
  (no Archived), A–Z order and the A–Z bar (BR-INT-07, BR-PERSON-09).
- [x] **AC15** — ⋮ → Remove: the reconnect leaves Upcoming and the profile; Undo brings it back.
- [x] **AC16** — The picker's Family chip shows only Family; All shows everyone.
