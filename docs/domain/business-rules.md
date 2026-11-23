# Business rules

Every rule has a stable ID. Unit tests reference the ID in their description (e.g. `test('BR-GOAL-03 …')`).
Status: **Draft** rules are proposals until the related feature spec is approved.

## Circles
- **BR-CIRCLE-01** (Draft): A person belongs to exactly one circle. (Multi-circle membership/tags may come later.)
- **BR-CIRCLE-02** (Draft): Default circles can be renamed or recolored. Deleting a circle requires moving its people to another circle.

## Goals & status
- **BR-GOAL-01** (Draft): A goal's cadence `n per period` gives a target interval `period_length / n`
  (week = 7 days, month = 30, quarter = 91, year = 365). Example: 2/week → every 3.5 days.
- **BR-GOAL-02** (Draft): Effective goal = the person's goal if present and enabled, otherwise the circle's goal, otherwise none.
- **BR-GOAL-03** (Draft): `next_due = last_interaction_at + target_interval`. With no interaction, the person is **Due** from the moment they are added.
- **BR-GOAL-04** (Draft): Status: `OnTrack` if now < next_due − 20% of the interval; `DueSoon` until next_due; `Due` on the day;
  `Overdue` after next_due; `NoGoal` if no effective goal.
- **BR-GOAL-05** (Draft): Any logged interaction counts toward the goal, whatever the medium. Preferred media only affect suggestions and quick actions.
- **BR-GOAL-06** (Draft): Archived people are excluded from status and from the Reach-out view.

## Reach-out view
- **BR-REACH-01** (Draft): Ordering: today's important dates → follow-ups due today/overdue → Overdue (most overdue first, relative to interval) → Due → DueSoon.

## Reminders
- **BR-REM-01** (Draft): Yearly important dates trigger a notification on each `reminder_offsets_days` before the date, at the user's chosen reminder time (default 09:00 local).
- **BR-REM-02** (Draft): Feb 29 dates are celebrated on Feb 28 in non-leap years.
- **BR-REM-03** (Draft): Notifications never include sensitive fact contents. They show only the name and the type of event.
- **BR-REM-04** (Draft): Logging an interaction with a person completes their open follow-ups that are due on or before now, after the user confirms.

## Data
- **BR-DATA-01** (Draft): Deletes are soft (`deleted_at`) and purged after 30 days, or immediately on "delete all data".
