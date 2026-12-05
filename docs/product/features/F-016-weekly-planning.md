# F-016 — Weekly planning ("Plan your week")

- **Status:** In progress (built 2026-12-01; device check pending)
- **Milestone:** M10
- **Personas:** P1 (many people, wants to choose who to see), P3 (busy, needs one calm moment a week)
- **Related:** BR-PLAN-01…05 (new), BR-FU-*, BR-REM-03/05/06, F-006 (follow-ups), F-007 (reminders), F-009 (reach out),
  [positioning.md](../positioning.md)

## Problem / user story
As P1, once a week I want a calm moment to choose who I'd like to connect with in the coming week, and when, so
that I reach out on purpose instead of logging after the fact or feeling behind.

This is the "weekly ritual instead of constant logging" from the positioning: one short moment a week, no scores.

## Scope
**In:**
- **Weekly planning reminder:** a notification on the planning day and time (default **Sunday 19:00**, on by default): "Plan your
  week: who would you like to connect with?" No names (BR-REM-03). Tap opens the planning flow.
- **Planning flow** (one screen, `screen-weekly-plan`), three short steps on one scroll:
  1. **Last week** (only if last week's plan has open items): each open planned item with **Move to this week** or
     **Let it go** (dismiss).
     Below it, a **collapsed** "Who you connected with last week" row (closed by default, an extra, not the focus):
     opening it lists the people with an interaction logged last week, so the user can decide who to contact next.
     Names only, no counts or percentages; tapping a name adds them to this week.
  2. **Suggestions:** people worth thinking about this week (BR-PLAN-02): important dates in the next 7 days, open
     follow-ups due in the next 7 days, people Overdue or Due by their goal, then favorites not contacted in 30+ days.
     At most 10, each with its reason ("Birthday Thursday", "Last talked 5 weeks ago"). A search field adds anyone.
  3. **This week:** each chosen person gets a **day** (Mon–Sun chips of the coming week, Today if planning mid-week),
     an optional **time** (time picker; no time = the daily reminder time) and an optional **note** ("ask about the
     move"). Save `btn-save-weekly-plan`.
- Each planned item **is a follow-up** (F-006) with the new optional **time** and `origin = weekly_plan`. It shows
  and behaves like any follow-up: profile, Upcoming, Reach out "Today", Done via logging (BR-REM-04).
- **Timed reminders:** a follow-up with a time reminds at that time, not at the daily reminder time (BR-PLAN-04).
  Follow-ups without a time are unchanged.
- **"This week" section on Reach out** (permanent): this week's open planned items from tomorrow to Sunday, by day
  ("Tue 19:00 · Maria · ask about the move"), with Log and Edit; items due today are in Today as before. A person with
  a plan this week is not repeated in Overdue / Due / Coming up (they already have a moment). While weekly planning
  is on it stays visible when empty ("Nothing planned yet"); a "Plan your week" link pinned above the list opens the flow, which
  is how to plan on days without the card. (BR-REACH-03)
- **Entry points:** the notification; a **"Plan your week"** card at the top of Reach out from the planning day until
  the plan is saved or the card is dismissed (that week); Settings → Reminders → **Weekly planning**.
- **Settings → Reminders → Weekly planning:** switch (on by default), day (Mon–Sun), time.
- Planning twice in a week edits the same week: already planned items show as chosen.

**Out (later):**
- Suggesting a time from the user's calendar (needs calendar access; privacy review).
- AI suggestions (M11+), "how to be there" guidance (parked).
- Group plans ("dinner with Nikos and Eleni"): one follow-up per person for now.
- Any statistics of planned vs done (deliberately: no scores, positioning).

## UX
- Tone: invitational, never "you failed". Headings "Last week", "Who's on your mind?", "This week".
- Empty suggestions: "No one stands out this week. Who's on your mind?" + the search field.
- A person chosen without a day defaults to the first day after today. Save is enabled with at least one person, or
  when only last week's items were handled.
- After saving: snackbar "Your week is planned" and back to Reach out; the card disappears.
- Follow-up sheet (F-006) gains an optional **Time** row ("Add a time"), so timed follow-ups can be edited anywhere.
- Follow-up cards show the time when set ("Tue 19:00").
- Light/dark, 200% text, TalkBack, Greek (ADR-0013).

## Data
- `FollowUp` gains **`due_time?`** (local `HH:MM`, NULL = daily reminder time) and **`origin`**
  (`manual` | `weekly_plan`, default `manual`; later `debrief` for M11). Existing rows → `manual`, no time.
- **New app settings:** `weekly_plan_enabled` (default true), `weekly_plan_day` (1–7, ISO weekday, default 7 = Sunday),
  `weekly_plan_time` (HH:MM, default 19:00), `weekly_plan_last_saved` (the week's Monday, `YYYY-MM-DD`),
  `weekly_plan_card_dismissed` (the week's Monday).
- A week runs Monday–Sunday in local time. "This week's plan" = follow-ups with `origin = weekly_plan` whose
  `due_date` falls in the planned week.
- Schema v12 (`follow_ups.due_time`, `follow_ups.origin`), with a v11→v12 migration test.

## Business rules
New (Draft): BR-PLAN-01…05. Touched: BR-FU-01 (time), BR-REM-01/05 (timed reminders, weekly notification).

## Acceptance criteria
- [ ] **AC1** — Given a fresh install (weekly planning on, Sunday 19:00), then a notification "Plan your week…" is
  scheduled every Sunday at 19:00 within the reminder window; no names; off with its switch or the master switch. (BR-PLAN-01)
- [ ] **AC2** — Tapping the notification opens the planning flow.
- [ ] **AC3** — On the planning day only, until the plan is saved or the card is dismissed, Reach out shows the "Plan
  your week" card at the top; other days never show it. (BR-PLAN-05)
- [ ] **AC4** — Suggestions list people with dates or follow-ups in the next 7 days, then Overdue/Due by goal, then
  favorites not contacted in 30+ days; each person once with the highest reason; at most 10; archived excluded.
  (BR-PLAN-02)
- [ ] **AC5** — Choosing Maria for Tuesday 19:00 with a note saves an open follow-up (`origin = weekly_plan`,
  due Tuesday, `due_time` 19:00, topics = the note); it shows on her profile and in Upcoming as "Tue 19:00".
- [ ] **AC6** — A follow-up with a time reminds at that time; without a time, at the daily reminder time; the circle
  follow-up rule still applies (BR-REM-06). (BR-PLAN-04)
- [ ] **AC7** — Last week's open planned items offer Move to this week (new day in this week, same time and note) and
  Let it go (dismissed). "Who you connected with last week" is collapsed by default; opened, it lists the people with an
  interaction last week (names only, no counts), and tapping one adds them to this week. (BR-PLAN-03)
- [ ] **AC8** — Opening the flow again in the same week shows already planned people as chosen; changes update them
  instead of adding duplicates. (BR-PLAN-03)
- [ ] **AC12** — Reach out shows "This week" after Today with this week's open planned items from tomorrow on, by day
  and time; a person planned this week doesn't also appear in Overdue / Due / Coming up; Log completes the item; with
  nothing planned it shows "Nothing planned yet" and the "Plan your week" link (hidden when planning is off).
  (BR-REACH-03)
- [ ] **AC9** — The follow-up sheet (F-006) can add, change and remove a time.
- [ ] **AC10** — Upgrading from schema v11 keeps every follow-up, with `origin = manual` and no time.
- [ ] **AC11** — New screens meet ADR-0013 (light/dark, 200% text, TalkBack, Greek).

## Test plan
- Unit (clock pinned): week boundaries (Mon–Sun, planning mid-week), `planSuggestions(...)` ordering and dedup
  (BR-PLAN-02), carry-over (BR-PLAN-03), timed reminder times incl. DST change days (BR-PLAN-04), weekly notification
  schedule within the 60-day window and cap (BR-PLAN-01, BR-REM-05).
- Repository: follow-up `due_time` / `origin` read/write; v11→v12 migration with data.
- Widget: planning flow steps, card on Reach out, settings rows, follow-up sheet time row, a11y + 200% text.
- E2E: `e2e/maestro/weekly_plan.yaml` (card → choose a person → day + time → saved → profile shows it).
- Device: Samsung A55 / Pixel 8 AVD: Sunday notification, timed follow-up reminder, tap opens the flow.
- Manual QA: `docs/qa/F-016.md`.

## Implementation notes
- The **plan week** (BR-PLAN-03): planning on a Saturday or Sunday plans the next Monday–Sunday; on a weekday, the
  current week. Day chips run from today to that week's Sunday (on Sunday: today + the 7 days of next week).
- The card (BR-PLAN-05) shows **only on the planning day** (owner 2026-12-01: "let it just show up on Sunday", don't
  overstimulate), until the plan is saved or dismissed.
- Planned items are follow-ups (`origin = weekly_plan`, optional `due_time`); `diffPlan` turns the edited plan into
  creates / updates / dismissals. "Move" updates the old follow-up instead of creating a new one.
- Test fakes keep weekly planning **off** so other features' tests don't see its card or notifications; F-016 tests
  and the settings repository test use the real default (on).

## Decisions (owner, 2026-12-01)
1. Weekly planning is **on by default, Sunday 19:00**.
2. Last week's connections are an **extra**: a collapsed row the user can open to help decide, not the main focus.
3. "Favorites not contacted in 30+ days" is a suggestion source.
4. Reach out gets a permanent **This week** section.
5. The card shows **only on the planning day** (Sunday by default), not mid-week or right after install.

## Change (F-021, 2026-12-03)
Planning lives on Upcoming: "Plan your week" is pinned there and the planner's route is `/upcoming/plan`. Reach out
lost the This week section (planned items show on their day) and the card became a one-line nudge on the planning
day, with the same conditions and ✕ (BR-UP-04).
