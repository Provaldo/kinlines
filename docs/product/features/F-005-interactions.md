# F-005 — Interactions: log, timeline, last contacted

- **Status:** Done (2026-11-23)
- **Milestone:** M3
- **Personas:** P1 (captures notes right after a conversation), P2 (meeting notes, last contacted), P3 (sees who
  they haven't called in a while)
- **Related:** ADR-0003, ADR-0013, ADR-0014, BR-INT-*, BR-PERSON-03/07, F-001, F-006 (follow-ups, M4),
  F-008 (goals, M5), F-011 (log after a quick action, M6)

## Problem / user story
As P1, right after talking to someone I want to log it in a few taps with a note about what we talked about, so that
I remember it next time, and so I can see who I haven't been in touch with lately.

## Scope
**In:**
- **Log an interaction**: medium (call, video call, message, social media, email, in person, other), date and time
  (default now, can be earlier), who reached out (me / them / not set), notes (optional).
- **Two ways in** (ux-flows Flow 2): "Log interaction" on the person page, and the People tab's **+** button becomes a
  small menu: **Add person** / **Log interaction** → pick a person (search; recently contacted first) → log sheet.
- **Timeline** on the person page: section "Interactions", newest first, chat-bubble style (reference-app mapping):
  bubbles from *me* on the right, from *them* (or not set) on the left, month separators as pills, medium icon + time,
  notes. The profile shows the latest 5 with "See all" → full timeline screen.
- Edit and delete (with Undo).
- **Last contacted**: on the profile header ("Last contacted 3 weeks ago" / "Not contacted yet") and in People list rows
  ("Friends · 3 weeks ago").
- **Sort** on the People tab: **A–Z** (default) or **Longest since contact** (never contacted first). Favorites stay on
  top in both (BR-PERSON-07).

**Out (later):**
- Follow-ups and "complete follow-ups when logging" (M4, F-006, BR-REM-04).
- Goals and due/overdue status (M5); "log this call?" after a quick action (M6, F-011).
- Rating how a conversation went (decided: not recorded). Attachments, call-log import.

## UX
- **Log sheet** (bottom sheet): medium chips with icons (Call, Video, Message, Social, Email, In person, Other);
  "When" row showing "Now" — tap to pick date and time (platform pickers, no future); segmented choice "Who reached
  out?" (Me · Them · —); notes (multi-line, optional). Save (`btn-save-interaction`). Logging takes ≤ 3 taps for
  "call, now, save" (vision G2).
- **Person picker** (from the + menu): full-screen list with search; people sorted by last contacted (most recent
  first), never-contacted after them A–Z; archived people not listed.
- **Timeline bubble**: medium icon + medium name + time ("Call · 18:40"), notes below (or "No notes"). Bubble colors
  come from tokens (me = primary container, them = surface raised); the side **and** a text label ("You reached out")
  show who initiated, never color/position alone. Tap → edit sheet with Delete.
- **People list sort**: a sort button in the app bar (`btn-sort`) opening a menu with the two options; the choice is
  remembered while the app runs.
- Empty timeline: "No interactions yet" + "Log interaction" button.

## Data
- `Interaction` (data-model.md): `id`, `person_id`, `occurred_at` (UTC), `medium`, `initiated_by` (me | them |
  unknown), `notes?`, timestamps. **Change proposed:** remove the optional `quality` field (decided: no rating).
- Schema v5: table `interactions` + index on (`person_id`, `occurred_at`).
- `last_interaction_at(person)` stays derived (max `occurred_at` of non-deleted interactions), computed in SQL for the
  list sort; not stored.

## Business rules
New (Draft): BR-INT-01…07 (see `business-rules.md`). Existing: BR-PERSON-03/07, BR-DATA-01, BR-GOAL-05 (later).

## Acceptance criteria
- [x] **AC1** — Given a person page, when the user taps "Log interaction", picks "Call" and saves, then an interaction
  with medium call, time = now and "who reached out" not set is stored, and it appears at the top of the timeline.
  (BR-INT-01)
- [x] **AC2** — Given the log sheet, when the user picks an earlier date and time, then it is saved with that time;
  times in the future can't be picked. (BR-INT-01)
- [x] **AC3** — Given the People tab, when the user taps + → "Log interaction", picks a person (searching by name) and
  saves, then the interaction is stored for that person. + → "Add person" still opens the add form.
- [x] **AC4** — Given the person picker, then people are ordered by last contacted (most recent first), then
  never-contacted A–Z; archived people are not listed. (BR-INT-07)
- [x] **AC5** — Given several interactions, then the timeline is newest first with month separators; "me" bubbles are
  on the right and labelled "You reached out", others on the left. (BR-INT-02)
- [x] **AC6** — Given more than 5 interactions, then the profile shows the latest 5 and "See all" opens the full
  timeline.
- [x] **AC7** — Given an interaction, when the user edits medium, time, who or notes, then the timeline and "last
  contacted" update; deleting it offers Undo. (BR-INT-06)
- [x] **AC8** — Given the last interaction was 21 days ago, then the profile shows "Last contacted 3 weeks ago" and
  the list row "… · 3 weeks ago"; with none, "Not contacted yet". (BR-INT-03, BR-INT-04)
- [x] **AC9** — Relative times: today, yesterday, 2–6 days, 1–4 weeks, 1–11 months, "over a year ago", using local
  calendar days and the injected clock. (BR-INT-04)
- [x] **AC10** — Given the sort "Longest since contact", then never-contacted people come first (A–Z), then the oldest
  last contact first; favorites remain on top, sorted the same way. A–Z is the default. (BR-INT-05)
- [x] **AC11** — Logging an interaction for someone updates their position under "Longest since contact" immediately.
- [x] **AC12** — Notes never appear in logs. (CLAUDE.md rule 9)
- [x] **AC13** — Logging "call, now" takes at most 3 taps from the person page (open sheet, Call, Save). (vision G2)
- [x] **AC14** — Log sheet, timeline, picker and full timeline meet ADR-0013 in light/dark and at 200% text; who
  initiated is conveyed by text, not only side or color; Greek text works.

## Test plan
- Unit (clock pinned): validation (no future), relative time buckets (boundaries 0/1/6/7/29/30/364/365 days),
  timeline ordering + month grouping, last-contacted, both sort orders incl. favorites and ties.
- Repository: CRUD + soft delete/undo; last-contacted per person in SQL; list sorted by last contact; v4→v5 migration
  with data.
- Widget: log sheet (3-tap path), + menu and picker, timeline (bubbles, separators, See all), edit/delete/undo, list
  rows and sort; one test per AC; `expectMeetsA11yGuidelines` at phone viewport.
- Golden: `InteractionItem` (me / them, with and without notes), light/dark/2×.
- E2E: `e2e/maestro/log_interaction.yaml`.
- Manual QA: `docs/qa/F-005.md`.

## Implementation notes
- Feature `interactions/`. Schema v5 (`interactions` + index `interactions_person_time`), v4→v5 data migration test.
- Last contacted comes from one grouped SQL query (`MAX(occurred_at)` per person); the "Longest since contact" sort
  is applied in the domain (`sortByLongestSinceContact`) on top of the A–Z list, so favorites rules stay in one place.
- `todayProvider` moved to `core/utils/clock_provider.dart` (shared by dates and interactions).
- Fix found by AC3: the tab pages are nested in the shell's Scaffold, so snackbars appeared in the outer Scaffold
  and covered the + button. The shell now gives the tab pages their own `ScaffoldMessenger`.
- The person page is a non-lazy scroll view (bounded content), so every section is built for screen readers.
- AC12: notes are never passed to `AppLogger`.

## Decisions (owner, 2026-11-23)
- Log from the person page and from the People tab's + menu (with a person picker).
- Record who reached out (optional); no conversation rating.
- Show "last contacted" in list rows and on the profile, with a "Longest since contact" sort.
- (2026-11-23, after review) List and picker rows say "contacted today" / "contacted yesterday" instead of a bare
  "today" / "yesterday"; the profile line stays "Last contacted today".
