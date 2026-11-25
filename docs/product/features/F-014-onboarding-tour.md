# F-014 — Onboarding tour

- **Status:** In progress (approved by the owner 2026-11-23; built 2026-11-25)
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
| 12 | Settings | Take the tour row | You're all set | Take the tour again from here any time. The people you just saw were examples: your own list starts empty. |

The last step has Done and no Skip. Texts live in `shared/i18n/app_en.arb` (`tour_*`); Greek comes with the M9
l10n pass.

## Open questions
- Step list and texts above: owner review.
