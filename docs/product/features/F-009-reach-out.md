# F-009 — Reach out (home)

- **Status:** Done (2026-11-24)
- **Milestone:** M5
- **Personas:** P1, P2
- **Related:** BR-REACH-*, BR-GOAL-*, BR-REM-*, ADR-0015, F-004 (Upcoming), F-006 (follow-ups), F-007 (reminders),
  F-008 (goals), design/ux-flows.md Flow 1

## Problem / user story
As P1, when I open the app I want to see right away who I should get in touch with today, so that keeping in touch
takes under a minute a day (vision G1).

## Scope
**In:**
- A new first tab **Reach out**; the app opens on it. Tabs: **Reach out · People · Upcoming · Settings**.
- Sections, in this order (BR-REACH-01), each hidden when empty:
  1. **Today**: important dates today (birthday, name day…) and follow-ups due today or overdue.
  2. **Overdue**: most overdue first, relative to their interval.
  3. **Due today**.
  4. **Coming up**: Due soon (next few days).
- A person appears once, in their highest section; their card shows avatar, name, circle, status ("Overdue · 5 days"),
  last contacted, preferred media icons, and the reason when it's a date/follow-up ("Birthday today",
  "Follow-up: ask about the exam" — topics shown in the app only).
- Card actions: tap → person page (on top of Reach out; Back returns there); **Log** button → log interaction for that person (F-005 sheet), after which they
  leave the list (and the follow-up prompt from F-006 still applies).
- **Daily summary notification** (owner decision 2026-11-23): at the reminder time, "Kinlines · N people to reach out
  to" when N ≥ 1 (Overdue + Due today on that day, assuming no new contact). No names (BR-REM-03). On by default;
  switch "Daily reach-out summary" in Settings → Reminders, also off when the master switch is off. Tap opens Reach
  out. Scheduled for the next 7 days, re-synced like other reminders (BR-REM-05).
- Empty state: "All caught up" with a hint to set contact goals (link to Settings → Contact goals) when no circle has a
  goal.

**Out (later):**
- Quick actions (call / WhatsApp) from the card: F-010 (M6).
- Snooze / skip for today.
- Home-screen widget.

## UX
- Header "Reach out", date line ("Monday, 23 November"), then sections with SectionHeader + counts.
- One gradient action per screen (reference-app.md): cards use a secondary **Log** button; the FAB "+" (same menu
  as People) is the primary action.
- Upcoming tab stays as is (next 60 days of dates and follow-ups).

## Data
No new tables. Uses goals (F-008), interactions, dates, follow-ups. New app setting `reach_out_summary` (true/false).

## Business rules
BR-REACH-01, BR-REACH-02 (new), BR-REM-07 (new), BR-GOAL-*.

## Acceptance criteria
- [ ] **AC1** — The app opens on Reach out; tabs are Reach out · People · Upcoming · Settings.
- [ ] **AC2** — Ordering: Today → Overdue (most overdue relative to interval first) → Due today → Coming up; empty
  sections are hidden. (BR-REACH-01)
- [ ] **AC3** — A person with a birthday today and an overdue goal appears once, under Today, with both reasons.
  (BR-REACH-02)
- [ ] **AC4** — Logging from a card removes the person from Overdue/Due (deleting that interaction from the timeline
  brings them back; logging has no undo, F-005).
- [ ] **AC5** — Archived people never appear. (BR-GOAL-06)
- [ ] **AC6** — Empty state "All caught up"; with no goals at all, it links to Contact goals.
- [ ] **AC7** — The daily summary is scheduled at the reminder time with the right count per day for the next 7 days;
  no notification on days with 0; no names in the text; off with its switch or the master switch. (BR-REM-07)
- [ ] **AC8** — Tapping the summary opens Reach out.
- [ ] **AC9** — Meets ADR-0013 (light/dark, 200% text, TalkBack reads status as text, Greek).

## Test plan
- Unit: `reachOut(...)` ordering/dedup (BR-REACH-01/02); `summaryCounts(...)` per day (BR-REM-07).
- Widget: one acceptance test per AC with fakes; a11y; 200% text.
- E2E (Maestro): `e2e/maestro/reach_out.yaml` (open → log from card → gone).
- Manual QA: `docs/qa/F-009.md`.

## Open questions
- None.

## Change (F-021, 2026-12-03)
Reach out is "act now": no This week section, no "+" and no plan link (they live on Upcoming); planned reconnects
show on their own day; on the planning day a one-line nudge opens the planner (BR-UP-04). Cards share their header
with Upcoming's rows (`PersonRowHeader`).
