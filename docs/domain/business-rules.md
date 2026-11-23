# Business rules

Every rule has a stable ID. Unit tests reference the ID in their description (e.g. `test('BR-GOAL-03 …')`).
Status: **Draft** rules are proposals until the related feature spec is approved.

## Circles
- **BR-CIRCLE-01** (Approved, F-001/F-002): A person belongs to exactly one circle. (Multi-circle membership/tags may come later.)
- **BR-CIRCLE-02** (Approved, F-001/F-002): Default circles can be renamed or recolored. Deleting a circle requires moving its people to another circle.
- **BR-CIRCLE-03** (Approved, F-001/F-002): A circle name is required. It is trimmed, and must be unique among non-deleted circles,
  ignoring case and accents ("Friends" = " friends ").
- **BR-CIRCLE-04** (Approved, F-001/F-002): At least one circle always exists; the last one cannot be deleted.
- **BR-CIRCLE-05** (Approved, F-001/F-002): Default circles are seeded once, on first launch. Deleted defaults are never re-seeded.
- **BR-CIRCLE-06** (Approved, F-001/F-002): Circles have a user-defined order (`sort_order`); a new circle goes last. Every circle list,
  filter and picker uses this order.
- **BR-CIRCLE-07** (Approved, F-001/F-002): An untouched default circle shows its localized name (`default_key`); once renamed, the
  user's name is shown in every language.

## People
- **BR-PERSON-01** (Approved, F-001/F-002): First name is required (trimmed, non-empty). All name fields are trimmed; empty optional
  fields are stored as null. Duplicate names are allowed.
- **BR-PERSON-02** (Approved, F-001/F-002): Display label = nickname (`display_name`) if set, otherwise "first last" (or first only).
- **BR-PERSON-03** (Approved, F-001/F-002): Lists are sorted by display label, ignoring case and accents (Unicode NFD, marks removed,
  lowercase), then by last name, then by creation time. Latin sorts before Greek.
- **BR-PERSON-04** (Approved, F-001/F-002): Search matches the start of any word in first name, last name or nickname, after the same
  normalization (case- and accent-insensitive; "ελενη" finds "Ελένη"). Archived and deleted people are excluded
  unless the "Archived" filter is active.
- **BR-PERSON-05** (Approved, F-001/F-002): Archiving sets `archived_at`; archived people are hidden from lists, search, statuses
  and Reach out (BR-GOAL-06) but keep all their data. Unarchiving clears it.
- **BR-PERSON-07** (Approved, F-001/F-002): Favorites (`is_favorite`) are listed first (sorted by BR-PERSON-03 among themselves),
  then everyone else. The "Favorites" filter shows only favorites. Favoriting doesn't change goals or status.
- **BR-PERSON-06** (Approved, F-001/F-002): Deleting a person is a soft delete (BR-DATA-01) and can be undone until the purge;
  in the UI, Undo is offered right after deleting.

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
- **BR-DATA-01** (Approved, F-001/F-002): Deletes are soft (`deleted_at`) and purged after 30 days, or immediately on "delete all data".
