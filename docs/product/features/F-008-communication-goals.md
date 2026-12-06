# F-008 — Communication goals

- **Status:** Done (2026-11-23)
- **Milestone:** M5
- **Personas:** P1 (keep in touch with close friends and family), P2 (quarterly check-ins with business contacts)
- **Related:** BR-GOAL-*, F-002 (circles), F-005 (interactions), F-009 (Reach out), F-014 (onboarding)

## Problem / user story
As P1, I want to say how often I'd like to be in touch with each circle (and with particular people), so that the app
can tell me who I'm drifting away from before it's been too long.

## Scope
**In:**
- **A goal per circle**: "**n** times per **week / month / quarter / year**" (n = 1–10), on or off, plus
  **preferred media** (any of call, video call, message, social media, email, in person).
- **Defaults** (owner decision, 2026-11-23), applied to the seeded circles on fresh installs and on upgrade:
  Close Friends 1/week · Flirts 1/week · Friends 2/month · Business 1/quarter · Family, Romantic and Acquaintances
  off (Family and Romantic since change 1, 2026-12-06). Custom circles start off.
- **Settings → Contact goals**: one page listing every circle with its goal ("1 per week", or "Off") and a switch;
  tapping a circle opens the goal editor (count, period, preferred media). A short intro line explains that each
  circle has its own goal. This page is a standalone screen so the onboarding tour (F-014) can show it.
- **Per-person override** on the person page: a "Contact goal" row ("Follows Close Friends · 1 per week") opening a
  sheet with **Circle goal** (default) · **Custom** (count, period, media) · **No goal**.
- **Status** per person (BR-GOAL-03/04): On track · Due soon · Due today · Overdue (N days). Shown on the person
  page next to "last contacted", and as a badge on People list rows for Due today / Overdue.
- Moving a person to another circle uses the new circle's goal (unless they have an override).
- Archived people have no status (BR-GOAL-06).

**Out (later):**
- Goals counted per medium ("2 calls a month"): any interaction counts (BR-GOAL-05).
- Snoozing someone; streaks/insights.
- Using preferred media for quick actions: F-010 (M6). In M5 they're shown on Reach out cards.

## UX
- Settings: new tile **Contact goals** ("How often to stay in touch") between Circles and Reminders.
- Goal editor (sheet): Switch "Goal on" · count stepper (− 1 +) · period chips (Week · Month · Quarter · Year) ·
  "Preferred ways" multi-select chips · Save. Summary line updates live: "About every 2 weeks".
- Person page: under the header, "Contact goal · 1 per week · Due in 3 days" (tap → override sheet).
- People list: StatusBadge "Overdue" / "Due today" on the row (text + icon, not color alone).
- Empty/edge: a person with no effective goal shows "No contact goal" on the profile and no badge.

## Data
New table `communication_goals` (data-model.md `CommunicationGoal`): `id`, `owner_type` (circle | person),
`owner_id`, `cadence_count`, `cadence_period` (week | month | quarter | year), `preferred_media` (JSON list),
`enabled`, timestamps; unique (`owner_type`, `owner_id`). A person row with `enabled = 0` means "No goal" for that
person; no person row means "follow the circle". The draft `remind_on_birthday` field is dropped (F-007 circle
reminder rules cover it). Schema v9 (v8 is F-007 change 1); the migration seeds the default goals for the seeded circles.

## Business rules
BR-GOAL-01 … BR-GOAL-07 (updated in this milestone, see business-rules.md).

## Acceptance criteria
- [ ] **AC1** — A fresh install has the default goals above; Settings → Contact goals lists every circle with its
  goal or "Off". (BR-GOAL-01)
- [ ] **AC2** — Changing a circle's goal (count, period, on/off, media) is saved and immediately changes the status of
  its people.
- [ ] **AC3** — With 1/week: last contact 3 days ago → On track; 6 days ago → Due soon (tomorrow); 7 days ago → Due
  today; 10 days ago → Overdue · 3 days. (BR-GOAL-01/03/04)
- [ ] **AC4** — A person never contacted becomes due one interval after they were added. (BR-GOAL-03)
- [ ] **AC5** — Any interaction, whatever the medium, resets the status. (BR-GOAL-05)
- [ ] **AC6** — A person's Custom goal wins over the circle's; "No goal" removes their status even if the circle has
  one; "Circle goal" follows the circle again. (BR-GOAL-02)
- [ ] **AC7** — Moving a person to another circle applies that circle's goal.
- [ ] **AC8** — People rows show "Overdue" / "Due today" badges; archived people show no status. (BR-GOAL-06)
- [ ] **AC9** — Upgrading from v8 keeps all data and seeds the default goals.
- [ ] **AC10** — New screens meet ADR-0013 (light/dark, 200% text, TalkBack, Greek).

## Test plan
- Unit (clock pinned): `effectiveGoal`, `targetInterval`, `contactStatus` table tests (BR-GOAL-01…05, 07).
- Drift: repository tests; v8 → v9 migration data test (defaults seeded, existing data intact).
- Widget: one acceptance test per AC with fakes; a11y light/dark; 200% text.
- Manual QA: `docs/qa/F-008.md`.

## Open questions
- None.

## Change 1 (owner, 2026-12-06)
- **Family and Romantic start without a goal** (BR-GOAL-07): people are usually in touch with them anyway, so a
  reminder isn't needed. The user can turn one on at any time. No upgrade step: no one else has the app yet.
- **A circle's goal can be changed from the circle itself**: Settings → Circles shows each circle's goal under its
  people count ("Goal: 1 per week" / "No contact goal"), and the circle's ⋮ menu has **Contact goal**, which opens the
  same goal sheet as Settings → Contact goals.
- **The goal sheet has a "Goal on" switch** (as the UX above always said). Off hides count, period and media but keeps
  them for when it's turned on again. A circle with no goal opens with the switch off.
- [x] **AC11** — Settings → Circles shows each circle's goal; ⋮ → Contact goal turns it on (Family: 1 per month) and
  off (Friends keeps 2 per month, now off), and the line updates.
