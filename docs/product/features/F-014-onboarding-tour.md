# F-014 — Onboarding tour

- **Status:** In progress (approved by the owner 2026-11-23; built 2026-11-25). **Change 1 (tour v2): Approved
  (owner, 2026-12-03); built 2026-12-06, phone check passed 2026-12-07. Change 2: Approved (owner, 2026-12-07),
  phone check pending**
- **Milestone:** M9 (can move earlier; it doesn't depend on M6–M8)
- **Personas:** P1, P2
- **Related:** F-008 (Contact goals page), F-009 (Reach out), design/reference-app.md, ADR-0013, ADR-0022,
  BR-TOUR-01..03

## Problem / user story
As a new user, I want a short guided tour of each page that points at the important buttons and explains them, so that
I know what the app can do and how to set it up (especially contact goals) without reading anything.

## Scope
**In:**
- Runs on first launch (Circles has no account) and can be replayed from **Settings → Take the tour**.
- **Read-only tour mode** (owner request, modelled on the reference app): the tour walks through the real pages one by
  one. Each step:
  - dims the whole page with a semi-transparent dark overlay;
  - cuts a **circle (or rounded spotlight) around one element** — no overlay there, so it stands out;
  - shows a tip bubble next to it with a title and one or two sentences;
  - offers only **Next** (last step: **Done**) and **Skip**. Nothing else on the page can be tapped.
- **Skip** asks for confirmation ("Skip the tour? You can take it again from Settings.") — Skip tour / Continue tour.
- **Sample data** (owner decision): during the tour the pages show a few made-up people, dates, follow-ups and goals
  held in memory only; the user's database is never read or written. Leaving the tour restores the real data.
- Steps (draft, ~10): Reach out (what "due" means, the Log button) → People (search, circle chips, +) → a person page
  (facts, dates, follow-ups, contact goal row) → Upcoming → Settings → **Contact goals** (each circle has its own
  goal; turn it on/off or set how often) → Reminders → Done.
- Back button / gesture = Skip (with the same confirmation).
- Accessible: TalkBack reads the tip and focuses Next; 200% text; respects reduced motion (no spotlight animation).

**Out:** interactive "try it" steps; video; per-feature tips after onboarding.

## UX
Spotlight overlay: `scrim` token at ~60% opacity, a transparent hole around the target with a thin brand-colored ring,
tip bubble on `surfaceRaised` with an arrow, step counter ("3 of 10"), Next (primary) and Skip (text) buttons.
Built in-house (an overlay + a painter cutting the hole around a target widget's bounds); no new package.

## Data
App setting `tour_completed` (true once Done or Skipped). No other storage; sample data lives in memory.

## Acceptance criteria
- [ ] **AC1** — First launch starts the tour; after Done or a confirmed Skip it never starts again by itself.
- [ ] **AC2** — Each step dims the page, spotlights its element and shows its tip; only Next / Skip respond.
- [ ] **AC3** — Skip asks for confirmation; "Continue tour" returns to the same step.
- [ ] **AC4** — The tour shows sample people; the real database is untouched (no rows read or written).
- [ ] **AC5** — Settings → Take the tour replays it; leaving shows the real data again.
- [ ] **AC6** — The Contact goals step explains per-circle goals, on/off and frequency.
- [ ] **AC7** — ADR-0013: TalkBack, 200% text, light/dark, Greek, reduced motion.

## Steps (draft for owner review)
12 steps, each on the real page with the sample data (Anna Berg — close friends, overdue, birthday in 5 days, a
follow-up in 2; Maria "Mum" — family; Nikos — friends; Leo Martin — business, met at a tech meetup):

| # | Page | Spotlight | Title | Text |
|---|---|---|---|---|
| 1 | Reach out | Anna's card | Who to reach out to | People whose contact goal is due show up here: overdue first, then today and coming up. |
| 2 | Reach out | Log button | Talked to them? | Tap Log to note a call, message or meeting. Their goal starts over from there. |
| 3 | People | Search | Find anyone | Search your people by name or nickname. |
| 4 | People | Close friends chip | Your circles | Filter people by circle: close friends, family, business and more. You can rename circles or add your own in Settings. |
| 5 | People | + button | Add people | Add someone by hand, import them from your phone's contacts, or scan their QR card. |
| 6 | Anna's page | Contact goal row | Contact goal | How often you want to be in touch with this person. It follows their circle's goal unless you set one just for them. |
| 7 | Anna's page | A fact | Remember the little things | Keep facts, important dates and follow-ups about each person in one place. Pin the ones that matter most. |
| 8 | Upcoming | Anna's birthday | What's coming up | Birthdays, anniversaries, name days and follow-ups, in date order. Reminders let you know in time. |
| 9 | Settings | Contact goals row | Contact goals | Decide how often you want to be in touch with each circle. |
| 10 | Contact goals | Close friends row | One goal per circle | Each circle has its own goal. Turn it on or off with the switch, or tap the circle to choose how often, for example once a week. |
| 11 | Settings | Reminders row | Reminders | Choose when reminders for birthdays, dates and follow-ups arrive. |
| 12 | Settings | Take the tour row | You're all set | Take the tour again from here any time. The people you just saw were only examples, not part of your data. |

The last step has Done and no Skip. Texts live in `shared/i18n/app_en.arb` (`tour_*`); Greek comes with the M9
l10n pass.

## Open questions
- Step list and texts above: owner review.

## Change 1 — Tour v2 (Approved, phone polish #18, 2026-12-03)

**Why:** on the phone the 12-step tour was "too much at once, nothing sticks". The owner wants: 1) the app's goal,
2) a map of the 4 tabs and what each is for, 3) then each tab's key parts, each replayable on its own.

**Shape:**
- **Part A — Welcome** (1 step, centred card, no spotlight).
- **Part B — The map** (4 steps, the spotlight on each bottom tab) + a closing step. Parts A and B run on first launch
  (6 steps, under a minute).
- **Part C — Each tab's tour** (2–3 steps): runs the **first time** the user opens that tab (or a person page) after
  the map, with the same Next / Skip (owner, 2026-12-03).
- **Replay:** Settings → Take the tour opens a short list: Whole tour · Welcome and map · Reach out · People · A person's
  page · Upcoming · Settings (`tour-part-<id>`).
- Same overlay, sample data sandbox (ADR-0022), Skip confirmation and a11y as today (BR-TOUR-02/03).

**Steps (draft texts, EN / EL):**

| Part | # | Spotlight | Title | Text |
|---|---|---|---|---|
| A | 1 | — | Welcome to Circles / Καλώς ήρθες | Stay close to the people who matter. Circles remembers the details and nudges you at the right moment, so you can just be there. / Μείνε κοντά στους ανθρώπους που μετράνε. Το Circles θυμάται τις λεπτομέρειες και σου θυμίζει την κατάλληλη στιγμή, ώστε εσύ απλώς να είσαι εκεί. |
| B | 2 | Reach out tab | Reach out / Επανασύνδεση | Today: who to get in touch with, and why. / Σήμερα: με ποιον να έρθεις σε επαφή και γιατί. |
| B | 3 | People tab | People / Άτομα | Everyone you care about, by circle, with what you know about them. / Όλοι όσοι νοιάζεσαι, ανά κύκλο, μαζί με όσα ξέρεις γι' αυτούς. |
| B | 4 | Upcoming tab | Upcoming / Προσεχώς | Your calendar and plans: birthdays, name days, reconnects, planning your week. / Το ημερολόγιο και τα σχέδιά σου: γενέθλια, γιορτές, επανασυνδέσεις, πλάνο εβδομάδας. |
| B | 5 | Settings tab | Settings / Ρυθμίσεις | Circles, contact goals, reminders and your data. / Κύκλοι, στόχοι επικοινωνίας, υπενθυμίσεις και τα δεδομένα σου. |
| B | 6 | — | That's the map / Αυτός είναι ο χάρτης | Each page shows you around the first time you open it. / Κάθε σελίδα θα σου δείξει τα βασικά την πρώτη φορά που θα την ανοίξεις. |
| C Reach out | 1 | A card | Why they're here / Γιατί είναι εδώ | A birthday today, a reconnect, or it's been a while. / Γενέθλια σήμερα, μια επανασύνδεση ή πέρασε καιρός. |
| | 2 | Log | Talked to them? / Μιλήσατε; | Note it here; their goal starts over. / Κατέγραψέ το εδώ· ο στόχος ξεκινά από την αρχή. |
| | 3 | ⋮ on the card | More / Περισσότερα | Postpone, or other ways to reach them. / Αναβολή ή άλλοι τρόποι επικοινωνίας. |
| C People | 1 | Search | Find anyone / Βρες οποιονδήποτε | By name or nickname. / Με όνομα ή παρατσούκλι. |
| | 2 | Circle chips | Your circles / Οι κύκλοι σου | Filter by circle; rename or add circles in Settings. / Φίλτραρε ανά κύκλο· μετονόμασε ή πρόσθεσε κύκλους στις Ρυθμίσεις. |
| | 3 | + | Add people / Πρόσθεσε άτομα | By hand, from your contacts, or by QR card. / Με το χέρι, από τις επαφές σου ή με κάρτα QR. |
| C Person page | 1 | Contact goal row | How often / Πόσο συχνά | How often you want to be in touch; it follows their circle unless you change it. / Πόσο συχνά θέλεις να τα λέτε· ακολουθεί τον κύκλο, εκτός αν το αλλάξεις. |
| | 2 | Facts | Remember the details / Θυμήσου τις λεπτομέρειες | Likes, dates, important people: all in one place. / Προτιμήσεις, ημερομηνίες, σημαντικά πρόσωπα: όλα σε ένα σημείο. |
| | 3 | Add a reconnect | Plan the next time / Σχεδίασε την επόμενη φορά | Pick a day and what to talk about. / Διάλεξε μέρα και τι θα πείτε. |
| C Upcoming | 1 | Calendar | Your month / Ο μήνας σου | Dots show what's on each day; tap a day to see it. / Οι τελείες δείχνουν τι έχει κάθε μέρα· πάτα μια μέρα για να τη δεις. |
| | 2 | Plan your week | Plan ahead / Σχεδίασε από πριν | Choose who to see this week. / Διάλεξε ποιους θα δεις αυτή την εβδομάδα. |
| | 3 | + | Add a reconnect / Πρόσθεσε επανασύνδεση | Pick someone and a day. / Διάλεξε άτομο και μέρα. |
| C Settings | 1 | Circles | Circles / Κύκλοι | Who belongs together: friends, family, work. Add, rename, turn off or pause a circle. / Ποιοι ανήκουν μαζί: φίλοι, οικογένεια, δουλειά. Πρόσθεσε, μετονόμασε, απενεργοποίησε ή βάλε σε παύση έναν κύκλο. |
| | 2 | Contact goals | Contact goals / Στόχοι επικοινωνίας | How often you want to be in touch with each circle. / Πόσο συχνά θέλεις να τα λέτε με κάθε κύκλο. |
| | 3 | Reminders | Reminders / Υπενθυμίσεις | When reminders arrive. / Πότε έρχονται οι υπενθυμίσεις. |
| | 4 | Security | Keep it private / Κράτα τα για σένα | Lock Circles with a PIN or your fingerprint. / Κλείδωσε το Circles με PIN ή με το δακτυλικό σου αποτύπωμα. |
| | 5 | Backup & data | Keep a copy / Κράτα αντίγραφο | Back up your data with a password and restore it on a new phone. / Κάνε αντίγραφο των δεδομένων σου με κωδικό και επανάφερέ τα σε νέο κινητό. |
| | 6 | Take the tour | Any time / Όποτε θες | Replay any part from here. / Ξαναδές οποιοδήποτε κομμάτι από εδώ. |

**Data:** `tour_completed` becomes a set of seen parts (`tour_seen`: `welcome`, `map`, `reach_out`, `people`, `person`,
`upcoming`, `settings`); an existing `tour_completed = true` counts as all seen (no tours pop up for current users).

**Rules (Draft):** BR-TOUR-01 changes to: Parts A + B start by themselves at app start until seen; each Part C starts
the first time its page opens after the map, until seen; Skip marks only that part as seen.

**Acceptance criteria (change 1):**
- [x] **AC8** — First launch shows Welcome + the map (6 steps) and nothing else.
- [x] **AC9** — Opening People for the first time afterwards starts its 3 steps; the second time, nothing.
- [x] **AC10** — Settings → Take the tour → People replays only the People part.
- [x] **AC11** — Users who already finished the old tour see no tour after the update.
- [x] **AC12** — ADR-0013 as AC7.

**Decisions (owner, 2026-12-03):** each tab's part starts by itself on the first visit; the texts are fine. The
Upcoming part follows F-021 (calendar, Plan your week, +).

**Implementation notes (2026-12-06):**
- The map's step titles are the tab names (`nav_*`).
- "Opens" = the app's page changes (a tab, a person page pushed on People), or the page the app starts on at a
  later launch. Right after the map the user is on Reach out: its part waits for the next visit (AC8).
- Skip during Welcome + map marks both as seen (they run as one); the whole tour replay marks all parts.
- A person's part shows the sample person (Anna), not the page that was opened.
- Sample data: Anna's reconnect is due today (not in 2 days), so her Reach out card has the ⋮ for step C-3.
- "Plan your week" only shows while the weekly plan is on (a fresh install's default, as in the sandbox).

## Change 2 (owner, phone check 2026-12-07): Security and Backup in the Settings part
The Settings part explained only Contact goals and Reminders. The owner wants the two sections that protect the
user's data in it too: **Security** (`settings-security`) and **Backup & data** (`settings-backup`), as steps 3 and 4
(table above); "Any time" moves to step 5. Other Settings rows keep their (i) info buttons (polish #16).
- [x] **AC13** — Settings' part has 5 steps: Contact goals, Reminders, Keep it private, Keep a copy, Any time; each
  spotlights its row.

## Change 3 (owner, phone check 2026-12-07): Circles first in the Settings part
Circles is one of the most important settings, and seeing it right before Contact goals makes the difference clear:
a circle is *who* belongs together, its goal is *how often* to be in touch. Circles (`settings-circles`) becomes step 1
of the Settings part (6 steps); the Contact goals text says "with each circle".
- [x] **AC14** — Settings' part: Circles, Contact goals, Reminders, Keep it private, Keep a copy, Any time.
