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

- **BR-CIRCLE-08** (Approved, F-020): An off circle is hidden from every circle list and picker except Settings → Circles;
  its people show without a circle and its goal doesn't apply; date reminders (with its rules) and reconnects are
  unchanged. Turning it on restores all of it. At least one circle stays on (also for Delete). A circle selected as
  the People filter when it is turned off (or deleted) falls back to All (ISSUE-019).
- **BR-CIRCLE-09** (Approved, F-020): A circle is paused while `paused_at` is set, until the user resumes it. While
  paused, its people (and their own goals) get no goal status and no notifications (dates or reconnects); everything
  still shows on Reach out on its day, in Upcoming and on profiles.
- **BR-CIRCLE-10** (Approved, F-020): Pause and off are independent and can both be set.

## People
- **BR-PERSON-01** (Approved, F-001/F-002): First name is required (trimmed, non-empty). All name fields are trimmed; empty optional
  fields are stored as null. Duplicate names are allowed.
- **BR-PERSON-02** (Approved, F-001/F-002): Display label = nickname (`display_name`) if set, otherwise "first last" (or first only).
- **BR-PERSON-03** (Approved, F-001/F-002): Lists are sorted by display label, ignoring case and accents (Unicode NFD, marks removed,
  lowercase), then by last name, then by creation time. Latin sorts before Greek.
- **BR-PERSON-04** (Approved, F-001/F-002): Search matches the start of any word in first name, last name or nickname, after the same
  normalization (case- and accent-insensitive; "ελενη" finds "Ελένη"); symbols and punctuation are word breaks
  ("αλεξανδρος" finds "'Αλέξανδρος", "marie" finds "Anne-Marie"; ISSUE-012). Archived and deleted people are excluded
  unless the "Archived" filter is active.
- **BR-PERSON-05** (Approved, F-001/F-002): Archiving sets `archived_at`; archived people are hidden from lists, search, statuses
  and Reach out (BR-GOAL-06) but keep all their data. Unarchiving clears it.
- **BR-PERSON-07** (Approved, F-001/F-002): Favorites (`is_favorite`) are listed first (sorted by BR-PERSON-03 among themselves),
  then everyone else. The "Favorites" filter shows only favorites. Favoriting doesn't change goals or status.
- **BR-PERSON-08** (Approved, F-001 change 1): Each People filter chip shows how many people it lists, e.g.
  "Friends (20)": All, Favorites and circles count people who aren't archived; Archived counts archived people. The
  counts ignore the search text. Chip order: All, Favorites, the circles, Archived; while no one is a favorite,
  Favorites moves to just before Archived (owner, 2026-12-06).
- **BR-PERSON-09** (Approved, F-001 change 2, owner 2026-12-06): An A–Z bar on the right of the People list (A–Z sort
  only; favorites stay on top and aren't on it) and of the person picker. A person's letter is the first character
  of their normalized display label, uppercase (accents removed); a digit or symbol is `#`. The bar shows each
  letter present once, in list order (Latin before Greek), and only when there are at least two. Tapping or dragging
  shows the letter big next to the finger and brings that letter's first person to the top; screen readers get one
  "Jump to letter" control stepping letter by letter.
- **BR-PERSON-06** (Approved, F-001/F-002): Deleting a person is a soft delete (BR-DATA-01) and can be undone until the purge;
  in the UI, Undo is offered right after deleting.

## Facts
- **BR-FACT-01** (Approved, F-003/F-004): A fact has a type (fixed list) and a non-empty text (trimmed); the title is optional.
- **BR-FACT-02** (Approved, F-003/F-004): Facts are listed pinned first, then grouped by type in the fixed type order, newest first
  within a type.
- **BR-FACT-03** (Approved, F-003/F-004): A sensitive fact's title and text are hidden until revealed; revealing lasts until the user
  leaves the profile and is never stored. Health facts are sensitive by default. Sensitive content never appears in
  notifications, logs or search (BR-REM-03).
- **BR-FACT-04** (Approved, F-003/F-004): Deleting a fact is a soft delete with Undo (BR-DATA-01).

## Gift ideas
- **BR-GIFT-01** (Approved, F-022): A gift idea has a non-empty trimmed text (≤ 200); `given_on` NULL = open, else given on
  that local day.
- **BR-GIFT-02** (Approved, F-022): The profile lists open ideas newest first, then Given (collapsed) by given day, newest
  first.
- **BR-GIFT-03** (Approved, F-022): Suggestions for person P: all non-deleted ideas of other (non-deleted) people,
  de-duplicated by normalised text (the newest spelling wins), minus texts P already has; filtered by the typed text
  (normalised "contains"); the ones sharing a word (≥ 3 letters) with P's `like` or `hope` facts first, then the rest;
  newest first in each group; no cap. Words must match after normalising (accents, case, symbols); there is no stemming,
  so Greek inflections ("χορός" / "χορού") don't match.
- **BR-GIFT-04** (Approved, F-022): Gift ideas are private: never in notifications, logs or search outside the profile.
  Upcoming shows only a count on a birthday row.

## Important people
- **BR-LINK-01** (Approved, F-003/F-004): An important person is either a person in the app (`related_person_id`) or a free-text name
  (`name`), never both and never neither.
- **BR-LINK-02** (Approved, F-003/F-004): A link between two people in the app is stored once and shown on both profiles; the other
  side shows the reverse relation: partner↔partner, parent↔child, sibling↔sibling, friend↔friend,
  colleague↔colleague, boss↔employee, other↔other. (`pet` is free-text only.)
- **BR-LINK-03** (Approved, F-003/F-004): A person can't be linked to themselves, and the same pair + relation can't exist twice (in
  either direction).
- **BR-LINK-04** (Approved, F-003/F-004): Links to a deleted person are hidden (and come back on Undo); links to an archived person are
  shown and marked "Archived".

## Important dates
- **BR-DATE-01** (Approved, F-003/F-004): A date is stored as `YYYY-MM-DD`, or `--MM-DD` when the year is unknown. It must be a valid
  day of that month (29 February allowed without a year).
- **BR-DATE-02** (Approved, F-003/F-004): A person has at most one birthday.
- **BR-DATE-03** (Approved, F-003/F-004): Next occurrence (local date, injected clock): yearly → the next date on or after today
  (Feb 29 → Feb 28 in non-leap years, BR-REM-02); one-off → the date itself, or none if it is in the past.
- **BR-DATE-04** (Approved, F-003/F-004): Age / years together = occurrence year − stored year; shown only when the year is known and
  the result is ≥ 0.
- **BR-DATE-05** (Approved, F-003/F-004): Upcoming = next occurrences within 60 days (today included) of non-archived, non-deleted
  people; sorted by date, then display label (BR-PERSON-03); grouped Today / This week (next 6 days) / Later.
- **BR-DATE-06** (Approved, F-003/F-004): Deleting a date is a soft delete with Undo (BR-DATA-01).

## Interactions
- **BR-INT-01** (Approved, F-005): An interaction has a medium (call | video_call | message | social_media | email | in_person |
  other) and a time (`occurred_at`, default now, never in the future). "Who reached out" is me | them | unknown
  (default unknown). Notes are optional and trimmed (empty → null).
- **BR-INT-02** (Approved, F-005): The timeline is newest first (`occurred_at` desc, then created desc), grouped by local month.
- **BR-INT-03** (Approved, F-005): Last contacted = the latest `occurred_at` of the person's non-deleted interactions; none →
  "Not contacted yet". It is derived, never stored.
- **BR-INT-04** (Approved, F-005): Relative time from local calendar days (injected clock): 0 → today, 1 → yesterday, 2–6 → N days,
  7–29 → N weeks (days ÷ 7, rounded down), 30–364 → N months (days ÷ 30, rounded down, max 11), ≥ 365 → over a year.
- **BR-INT-05** (Approved, F-005): People sort "Longest since contact": never-contacted first (A–Z, BR-PERSON-03), then by last
  contacted ascending, ties A–Z. Favorites stay on top in every sort (BR-PERSON-07), sorted the same way among
  themselves. A–Z is the default sort.
- **BR-INT-06** (Approved, F-005): Deleting an interaction is a soft delete with Undo (BR-DATA-01).
- **BR-INT-07** (Approved, F-005; changed by owner 2026-12-06): The person picker (Log, Add reconnect, Upcoming's
  "+") lists non-archived people A–Z (BR-PERSON-03), with the circle filter chips (BR-PERSON-08, no Archived) and
  the A–Z bar (BR-PERSON-09). Before: most recently contacted first.

## Follow-ups
- **BR-FU-01** (Approved, F-006): A follow-up has a due **day** (local, today or later when created), optional topics (trimmed,
  empty → null) and `notify` (Yes / No, default Yes, BR-REM-06). Approved (F-016): an optional `due_time` (HH:MM) and an
  `origin` (manual | weekly_plan).
- **BR-FU-02** (Approved, F-006): An open follow-up whose day is before today is **overdue** by (today − day) days.
- **BR-FU-03** (Approved, F-006; **replaced by BR-UP-01**, F-021): Upcoming shows open follow-ups of non-archived, non-deleted people: overdue ones first (oldest
  first, section "Overdue"), then within the 60-day window together with dates (BR-DATE-05); on the same day,
  follow-ups come before dates, then by display label.
- **BR-FU-04** (Approved, F-006): Done and Dismiss set the status (open → done / dismissed); both can be undone right after.
  Dismiss is labelled **Remove** ("Reconnect removed") and is also on Upcoming's ⋮ (owner, 2026-12-06).
  Done via logging stores `completed_by_interaction_id` (BR-REM-04).
- **BR-FU-05** (Approved, F-006): Follow-up topics are private: never in notifications, logs or search (BR-REM-03).
- **BR-FU-06** (Approved, F-006, owner 2026-12-03): **Reschedule** moves an open follow-up to a new day in one step. Quick
  days: **Tomorrow** (today + 1); **This weekend** (the next Saturday; on a Saturday, Sunday; on a Sunday it's the next
  Saturday, shown as "Next weekend"); **Next week** (the next Monday). An option that lands on the same day as an earlier
  one is left out. **Pick a day** takes today or later, then an optional time. Topics, Remind me, origin and the time are
  kept (Pick a day may set a new time). It can be undone right after.

## Goals & status
- **BR-GOAL-01** (Approved, F-008): A goal is `n per period` (n = 1–10; week = 7 days, month = 30, quarter = 91,
  year = 365). Target interval = `period_days / n`; the due offset in whole days is the interval rounded half up,
  at least 1. Example: 2/month → 15 days; 2/week → 4 days.
- **BR-GOAL-02** (Approved, F-008): Effective goal: a person-level goal that is enabled → that goal; a person-level goal
  that is disabled → **no goal** ("No goal" override); no person-level goal → the circle's goal if enabled; else none.
- **BR-GOAL-03** (Approved, F-008): `due_day = start_day + offset`, where `start_day` is the local day of the last
  interaction, or the day the person was added if there is none (owner decision 2026-11-23: never due immediately).
- **BR-GOAL-04** (Approved, F-008): Status on local day `today`: `Overdue` (by `today − due_day` days) if today > due_day;
  `DueToday` if equal; `DueSoon` if `due_day − today ≤ max(1, round(20% of the interval))`; otherwise `OnTrack`;
  `NoGoal` without an effective goal.
- **BR-GOAL-05** (Approved): Any logged interaction counts toward the goal, whatever the medium. Preferred media only affect suggestions and quick actions.
- **BR-GOAL-06** (Approved): Archived people are excluded from status and from the Reach-out view.
- **BR-GOAL-07** (Approved, F-008): Default circle goals (owner decisions 2026-11-23 and 2026-12-06): Close Friends,
  Flirts 1/week · Friends 2/month · Business 1/quarter · Family, Romantic, Acquaintances off (people are usually in
  touch with family and partners anyway). Custom circles start without a goal. Any of them can be turned on later.

## Reach-out view
- **BR-REACH-01** (Approved, F-009): Sections in order: **Today** (important dates today; follow-ups due today or
  earlier) → **Overdue** (by `(today − due_day) / interval` descending, then name) → **Due today** (by name) →
  **Coming up** (DueSoon, by due day, then name). Empty sections are hidden.
- **BR-REACH-03** (Approved, F-016; **retired by BR-UP-04**, F-021: no This week section): **This week** comes right after Today: open follow-ups with `origin = weekly_plan`
  due from tomorrow to this Sunday, by day, time (untimed last), then name. People in it are left out of Overdue, Due
  today and Coming up. While weekly planning is on it stays visible when empty ("Nothing planned yet"), and a
  "Plan your week" link is pinned above the list (it doesn't scroll away; hidden while the card shows): the way into
  the flow on days without the card, BR-PLAN-05.
- **BR-REACH-02** (Approved, F-009): A person appears once, in the first section that applies, listing every reason
  (e.g. "Birthday today" and "Overdue · 5 days").

## Upcoming
- **BR-UP-01** (Approved, F-021; replaces BR-FU-03): the Upcoming list shows open reconnects and dates from **tomorrow**
  up to day 59, grouped This week / Later, one row per person per day; on a day, reconnects before dates, then by name.
  Today and waiting items are only on Reach out.
- **BR-UP-02** (Approved, F-021): the calendar shows, for any month, each day's dates (yearly repeats) and open
  reconnects from today on; one dot per item by kind, up to 3; a day with more shows only "3+" (no dots), in the
  colour of its most frequent kind (owner, 2026-12-06). It opens on this month with today selected. Past days are
  empty.
- **BR-UP-03** (Approved, F-021): dot kinds: reconnect, birthday, name day, other (anniversary, custom).
- **BR-UP-04** (Approved, F-021; changes BR-REACH-01/03, BR-PLAN-05): Reach out has no This week section; planned
  reconnects show on their day like other reconnects. On the planning day (BR-PLAN-05 conditions) Reach out shows a
  one-line nudge to the planner instead of the card; "Plan your week" and "+ Add a reconnect" live on Upcoming.

## Reminders
- **BR-REM-01** (Approved, F-007): Important dates trigger a notification on each `reminder_offsets_days` before the date, at
  the daily reminder time (default 09:00 local). Defaults when a date is created: birthday and anniversary `[7, 0]`;
  name day and custom `[0]`. Follow-ups with `notify` remind on their day at the reminder time.
- **BR-REM-02** (Approved, F-007): Feb 29 dates are celebrated on Feb 28 in non-leap years.
- **BR-REM-03** (Approved, F-007; changed 2026-12-01): Notifications never include a name, fact contents, topics or
  labels: only the type of event and when ("A birthday tomorrow", "A follow-up for today"), because some phones show
  the text on the lock screen (ISSUE-013). Tapping opens the person.
- **BR-REM-04** (Approved, F-007): Logging an interaction with a person completes their open follow-ups that are due today or
  earlier, after the user confirms.
- **BR-REM-06** (Approved, F-007; changed 2026-12-03): Dates: the date's explicit `reminder_offsets_days` if set;
  otherwise its person's circle rule for that kind (`circles.reminder_rules`); otherwise the app default (BR-REM-01).
  `[]` means no reminder. Follow-ups: only their own `notify` (Yes / No, Yes by default); circles have no follow-up rule
  (owner: one choice made when creating it is simpler; schema v14 turned "like the circle" into the circle's answer).
- **BR-REM-08** (Approved, F-007 change 1): A reminder is `n` (0–9) `unit` (hour | day | week | month) before a date.
  Days, weeks and months fire at the daily reminder time on the date minus that many calendar days / weeks / months
  (clamped to the month's last day). Hours fire at 00:00 local on the date minus `n` hours. At most 5 per date, no
  duplicates; an empty set means Off.
- **BR-REM-07** (Approved, F-009): Daily reach-out summary: on each of the next 7 days, at the reminder time, one
  notification "Kinlines · N people to reach out to" where N = people Overdue or Due today on that day assuming no new
  contact; none when N = 0. No names. On by default (`reach_out_summary`), off with its switch or the master switch.
  It counts toward the 60-notification cap (BR-REM-05) and is kept only after date and follow-up reminders of the same
  day.
- **BR-REM-05** (Approved, F-007): Reminders are reconciled from the data: the scheduler computes every reminder in the next
  60 days (at most 60, nearest first) and re-syncs on app start, after any change to dates, follow-ups, people or
  reminder settings, and at local midnight. Nothing is scheduled for archived/deleted people, done/dismissed
  follow-ups, reminders turned off per item, or when the master switch is off.

## Weekly planning
- **BR-PLAN-01** (Approved, F-016): When `weekly_plan_enabled` and the master reminder switch are on, one notification
  "Plan your week" is scheduled on each `weekly_plan_day` at `weekly_plan_time` within the reminder window. No names
  (BR-REM-03). It counts toward the cap (BR-REM-05).
- **BR-PLAN-02** (Approved, F-016): Suggestions for the coming 7 days, each person once under their first reason, in this
  order: important date in the next 7 days, open follow-up due in the next 7 days (or overdue), contact status
  Overdue then Due (BR-GOAL-*), favorite with no interaction in 30+ days. People already planned this week are shown
  as chosen. At most 10; archived and deleted people excluded.
- **BR-PLAN-03** (Approved, F-016): A week runs Monday–Sunday, local time. Planning creates or updates follow-ups with
  `origin = weekly_plan` (one per person per week; re-planning updates it). Last week's open planned items can be moved
  (new day this week, same time and topics) or let go (dismissed). "Who you connected with last week" (people with an
  interaction in the previous Mon–Sun) is collapsed by default. No counts or ratios of planned vs done are shown.
- **BR-PLAN-04** (Approved, F-016): A follow-up with `due_time` reminds at that local time on its day; without one, at the
  daily reminder time (BR-REM-01). BR-REM-06 still decides whether it reminds.
- **BR-PLAN-05** (Approved, F-016; the card is a one-line nudge since BR-UP-04): The "Plan your week" card shows on Reach out **only on the planning day** (owner
  2026-12-01: don't overstimulate), while weekly planning is on, the plan week (BR-PLAN-03) has no saved plan
  (`weekly_plan_last_saved`) and the card wasn't dismissed for it (`weekly_plan_card_dismissed`). On other days the
  flow is reached from the This week section, Settings or the notification.

## Contacts
- **BR-CONTACT-01** (Approved, F-010): Import copies first / last name, nickname, phone numbers, emails and birthday (as a
  birthday important date, BR-DATE-02) of each picked phone contact, and stores the phone contact id. Only picked
  contacts are stored.
- **BR-CONTACT-02** (Approved, F-010): A phone contact already linked to a (non-deleted) person can't be imported again;
  the list shows it as "Already in Kinlines".
- **BR-CONTACT-03** (Approved, F-010): Update from phone adds numbers and emails that aren't there yet (compared by
  normalized value) and a birthday if none exists; it never deletes or changes anything already in Kinlines.
- **BR-CONTACT-04** (Approved, F-010): Numbers are stored as entered and normalized to international format (E.164) for
  links and comparisons, using the phone's region when the number has no country code. The region is the country
  picked in Settings → Country for phone numbers, else (Automatic) the SIM / network country on Android, else the
  device locale's country (ADR-0018).

## Quick actions
- **BR-QA-01** (Approved, F-011): An action is shown when the person has what it needs (a number for call / SMS / number
  apps, an email, or a handle) and its app can be opened on this phone. Order: the person's preferred ways (F-008)
  first, then call, SMS, email, chat apps A–Z.
- **BR-QA-02** (Approved, F-011): Returning to Kinlines after an action prompts once to log it, with the medium mapped:
  call → call; SMS and chat apps → message; Instagram / Facebook / LinkedIn → social media; email → email. Logging uses
  the current time.
- **BR-QA-03** (Approved, F-011): Kinlines sends nothing itself; actions only open the other app with the number or handle.

## Contact exchange
- **BR-CARD-01** (Approved, F-015): A shared card holds only what the user chose: name, title, company, note (My card
  only) and the ticked numbers / emails / handles. Never notes, facts, dates, interactions, important people or circle.
- **BR-CARD-02** (Approved, F-015): Exchange is direct: a QR code holds the vCard itself, files go through the phone's
  share sheet. Kinlines uploads and hosts nothing.
- **BR-CARD-03** (Approved, F-015): A received card becomes a person with its name, methods (as received,
  BR-CONTACT-04) and title / company as an occupation fact. If a non-deleted person shares a normalized number or a
  case-insensitive email, Kinlines offers to update them (BR-CONTACT-03) instead of adding a duplicate.
- **BR-CARD-04** (Approved, F-015): "Met on" defaults to today (local day, injected clock); "Met at" is optional free
  text (max 100 characters).
- **BR-CARD-05** (Approved, F-015): Cards are vCard 3.0. A card larger than a readable QR code (to be measured; target
  QR version ≤ 15 at error correction M) can't be shown as QR; the user is offered the share sheet instead.
- **BR-CARD-06** (Approved, F-015): Sharing another person's details asks for confirmation each time, naming the
  person; sharing my own card doesn't.

## Data
- **BR-DATA-01** (Approved, F-001/F-002): Deletes are soft (`deleted_at`) and purged after 30 days, or immediately on "delete all data".
- **BR-DATA-02** (Approved, F-013): "Delete all data" needs the localized confirmation word typed (BR-BACKUP-04) and the
  app lock if on (BR-LOCK-06). It erases the database file and its key, all settings, secure-storage entries (PIN,
  lock counters) and scheduled notifications; the app restarts like a fresh install with a new key and the seeded
  circles.

## App lock
- **BR-LOCK-01** (Approved, F-012): The lock is optional and off by default. Turning it on always sets a PIN; the user
  chooses *Unlock with*: biometrics (PIN as the backup) or PIN only. Biometrics can be chosen only when the phone has
  them enrolled; if they stop being available, the PIN is used.
- **BR-LOCK-02** (Approved, F-012): The app locks on every cold start and on resume when it was in the background
  (paused / hidden, not merely inactive) for at least *Lock after*: 0, 30, 60 (default), 300, 900 or 3600 seconds.
  Time comes from the injected clock; a clock that went backwards counts as expired.
- **BR-LOCK-03** (Approved, F-012): A PIN has 4–8 digits and is not all the same digit nor a straight ascending or
  descending run. It is stored only as a salted slow hash in secure storage.
- **BR-LOCK-04** (Approved, F-012): After 5 wrong PINs in a row the pad waits 30 s; each further wrong PIN doubles the
  wait, up to 15 min. The count and wait survive restarts; a right PIN (or biometric unlock) resets them. Data is
  never wiped because of wrong tries.
- **BR-LOCK-05** (Approved, F-012): Forgot PIN: biometrics (if chosen and available), else the phone's own screen lock,
  then a new PIN. Without either, only "Delete all data" is offered.
- **BR-LOCK-06** (Approved, F-012/F-013; Export added by F-023): While the lock is on, turning it off, changing
  the PIN or method, backing up, exporting, replacing data and deleting all data ask to unlock again first.
- **BR-LOCK-07** (Approved, F-012): "Hide content in recent apps" (on by default when the lock is turned on) replaces
  the app-switcher preview with a plain screen. On Android 13+ it doesn't block screenshots.

## Onboarding tour
- **BR-TOUR-01** (Approved, F-014 change 1): The tour comes in parts: Welcome + the map of the tabs (A + B), and one
  part per page (C: Reach out, People, a person's page, Upcoming, Settings). A + B start by themselves at app start
  until seen. After that, each page's part starts the first time that page opens (a change of page, or the page the
  app starts on at a later launch; not the page under the map right after it). Done or a confirmed Skip marks the
  running parts as seen (`tour_seen`); a finished v1 tour (`tour_completed`) counts as all seen. Settings → Take
  the tour replays the whole tour or one part at any time. "Delete all data" clears it like every
  setting (BR-DATA-02), so the tour shows again at the next start, as on a fresh install.
- **BR-TOUR-02** (Approved, F-014, ADR-0022): The tour shows made-up sample people in a sandbox of its own (an
  in-memory database, gone when the tour ends). It never reads or writes the user's data; the only write is
  `tour_completed`.
- **BR-TOUR-03** (Approved, F-014): During the tour only Next / Done and Skip respond. Skip and Android back ask
  "Skip the tour?"; Continue tour (or back again) returns to the same step.

## Backup & restore
- **BR-BACKUP-01** (Approved, F-013): A backup holds all database tables (soft-deleted rows included, so deletions can be
  merged) plus `backup_info`, encrypted with a key derived from the user's password (≥ 8 characters, entered twice,
  never stored). Kinlines never sends it anywhere itself: the user saves or shares it.
- **BR-BACKUP-02** (Approved, F-013): The temporary backup file is deleted after saving / sharing and at start-up;
  `last_backup_at` records the time of the last successful backup.
- **BR-BACKUP-03** (Approved, F-013): **Merge** (the default) matches rows by ID: rows only in the backup are added;
  rows in both keep the version with the later `updated_at` (a tie keeps the current one), including soft
  deletions, except that a row never changed on this phone (`updated_at` = `created_at`, e.g. a freshly seeded
  default circle or goal) takes the backup's version (owner, 2026-12-06); rows only on this phone are kept. Default circles match by `default_key` and references are remapped.
  Merging the same backup twice changes nothing. Imported people lose `phone_contact_id` /
  `phone_contact_synced_at` when the backup's `install_id` isn't this install's. This phone's default card is kept;
  settings follow BR-BACKUP-05.
- **BR-BACKUP-04** (Approved, F-013): **Replace** is offered only as a secondary step after the backup is opened, and
  runs only after the user types the localized confirmation word (compared ignoring case and accents) and passes the
  app lock if on. It deletes all current data and imports the backup's.
- **BR-BACKUP-05** (Approved, F-013): Security and device settings are never exported or imported: app lock settings,
  PIN, lock counters, `hide_in_recents`, `install_id`, `last_backup_at`, `reminder_permission_asked` and
  `usage_report_id`. After Merge or Replace is chosen the app asks "Also restore:" with two checkboxes, both unticked:
  **Settings** and **Usage numbers** (the second only when the backup has them); **Restore** goes on, dismissing or
  Cancel restores nothing (owner, 2026-12-07). Settings unticked keeps all of this phone's settings. Settings ticked:
  Replace replaces the other settings with the backup's; Merge takes the backup's value for each setting it has and
  keeps the rest. Usage numbers follow BR-USAGE-05. Circles (on/off, paused) are data, never settings (owner,
  2026-12-06).
- **BR-BACKUP-06** (Approved, F-013): A backup with an older schema is upgraded with the app's migrations before
  import; one with a newer schema or unknown `format_version` is refused.
- **BR-BACKUP-07** (Approved, F-013): A restore is all or nothing: any error leaves the data as it was. Reminders are
  re-scheduled afterwards.

## Export
- **BR-EXPORT-01** (Approved, F-023): The user can export Birthdays, Name days, Important dates (other kinds),
  Contacts, Notes and Interactions, one or more at a time, for all circles (default) or the chosen ones. Dates go
  into one calendar file (`.ics`), Contacts into a `.vcf` (vCard 3.0), Notes (each person's Notes field plus facts;
  sensitive facts only when ticked) and Interactions into `.csv` files. Soft-deleted rows and archived people are
  never exported; people in a turned-off circle only when that circle is chosen (owner, 2026-12-13).
- **BR-EXPORT-02** (Approved, F-023): Calendar file (iCalendar, RFC 5545): one all-day `VEVENT` per date, titled
  "<display name>'s birthday / name day / <label>" in the app language; yearly dates get `RRULE:FREQ=YEARLY`
  (29 February → 28 February in other years, BR-REM-02); a date without a year starts in the current year; one-off
  dates have no rule. Each event's `UID` is derived from the date's id, so exporting again gives the same UIDs.
  Text is escaped and lines are folded as RFC 5545 requires. No alarms (owner, 2026-12-13).
- **BR-EXPORT-03** (Approved, F-023): CSV files are UTF-8 with a byte-order mark (so Greek opens in Excel), comma
  separated, a header row in the app language, RFC 4180 quoting (fields with `,` `"` or line breaks are quoted, `"`
  doubled), dates as `YYYY-MM-DD`. A field starting with `=`, `+`, `-`, `@`, tab or carriage return gets a leading
  `'` so spreadsheets show it as text instead of running it (formula injection).
- **BR-EXPORT-04** (Approved, F-023): While the app lock is on, Export asks to unlock first (BR-LOCK-06). The screen says
  the files are not encrypted. Files leave the app only by Save to device or Share; Kinlines sends nothing itself;
  temporary files are deleted after saving / sharing / cancelling and at start-up (as BR-BACKUP-02).

## Usage and feedback
- **BR-USAGE-01** (Approved, F-017, ADR-0023): Only counts are stored: per local day, how many times each key from a fixed
  list happened (app opened, a tab shown, a feature used, a setting changed). Never names, notes, dates, numbers,
  setting values or any other content. The one exception, sent only in the report: the chosen appearance and colour
  theme (BR-THEME-03, owner 2026-12-22).
- **BR-USAGE-02** (Approved, F-017): A day counts as "used" when the app came to the foreground that day. Weeks are
  counted from `usage_since` (week 1 = its first 7 days). The tour's sample pages count nothing.
- **BR-USAGE-03** (Approved, F-017, ADR-0024): Nothing leaves the phone except when the user taps Send on the
  preview, which shows the exact data; the app then sends that report once, over HTTPS, to the usage server, signed
  with this install's key. Nothing is sent in the background or retried by itself. The report (JSON, format in
  `engineering/usage-report-format.md`) is built from the counts, sizes (numbers of people, circles, open
  follow-ups), the version, a random report id, the chosen appearance and colour theme (format 2, F-026) and the
  user's own answers; the comment is the user's own text
  (at most 2 000 characters). Feedback answers are cleared after a successful send and kept if it fails. A report
  needs an answer for every part ("Not sure" and "Haven't tried it" count); the comment stays optional (owner,
  2026-12-06).
- **BR-USAGE-04** (Approved, F-017): Counting is on by default. Turning it off stops counting and keeps the counts
  so far (still shown and shareable); turning it on carries on from them. Reset (after confirming) deletes the counts and sets `usage_since` to today.
- **BR-USAGE-05** (Approved, F-017): A backup holds the usage counts and usage settings (`usage_enabled`,
  `usage_since`, `usage_invite`, `usage_invite_later`; not `usage_report_id`). They are restored only when the user
  ticks **Usage numbers** (BR-BACKUP-05), and then, on Merge as on Replace, the backup's replace this phone's: counts
  are never added up or mixed (owner, 2026-12-07). Delete all data clears them (BR-DATA-02).
- **BR-USAGE-06** (Approved, F-017): The invitation card shows on Reach out from 60 days after `usage_since`, only while
  counting is on. Review opens Your usage; Not now hides it for 30 days; Don't ask again hides it
  for good. A card only, never a notification. Sharing from Your usage also hides it for good.

## Appearance and themes
- **BR-THEME-01** (Approved, F-026): Appearance is Light, Dark or System (default); System follows the phone's setting live.
- **BR-THEME-02** (Approved, F-026, ADR-0029): A colour theme sets the surfaces, text, outlines, the brand colours
  (primary, its container, the gradient) and the bottom bar. Circle, status and error colours keep their hue in every
  theme; a theme may use its own deeper or lighter shade of them. Every theme's light and dark variants meet
  ADR-0013's contrast pairs, those colours on its surfaces included.
- **BR-THEME-03** (Approved, F-026): Changing either counts once under settings changed (`setting.appearance`,
  `setting.color_theme`); picking the current one again counts nothing. The usage report also carries the two current
  choices (`prefs`, format 2) and no other setting value (BR-USAGE-01).

## Crash reports
- **BR-CRASH-01** (Approved, F-025, ADR-0028): A Dart error is recorded on the phone as its type, its stack frames
  (frames outside `package:kinlines` and `dart:` reduced to the package name), the app version, build and flavor, and
  the OS and its version. The error message is never kept (it can hold user text); no device model, locale, time
  zone or database ids.
- **BR-CRASH-02** (Approved, F-025): Errors with the same signature (type + top 5 app frames) are one entry with a
  count and the first and last local day seen. At most 20 entries (the oldest goes first); entries not seen for 90
  days are dropped at start-up.
- **BR-CRASH-03** (Approved, F-025): Problems are listed only under Settings → Problem reports. Nothing leaves the
  phone except when the user taps Send on the preview, which shows the exact data (as BR-USAGE-03), including an
  optional comment of the user's own (at most 2 000 characters, not stored). Sent entries are removed; a failed
  send keeps them and says so.
- **BR-CRASH-04** (Approved, F-025): The crash log is never in a backup and is erased by Delete all data.
