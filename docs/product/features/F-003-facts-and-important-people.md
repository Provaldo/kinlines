# F-003 — Facts and important people

- **Status:** Done (2026-11-23)
- **Milestone:** M2
- **Personas:** P1 (rich memory of each person), P2 (occupation, company, meeting notes)
- **Related:** ADR-0003, ADR-0009, ADR-0013, BR-FACT-*, BR-LINK-*, F-001, F-004

## Problem / user story
As P1, I want to save the things people tell me (a nickname, an inside joke, a fear, their sister's name) on their
profile, so that the next conversation picks up where the last one left off.

## Scope
**In:**
- **Facts** on a person: type, optional title, text, pinned, sensitive. Add, edit, delete (with Undo).
- **Important people** on a person: a relation (partner, sister, boss…) to either **another person in the app** or a
  **free-text name** ("Marco", "Luna the dog"), with optional notes. Add, edit, delete (with Undo).
- Links between two people in the app show on **both** profiles; the other side shows the reverse relation
  ("Eleni → sister: Maria" also shows on Maria as "sister: Eleni"; "Nikos → boss: Anna" shows on Anna as
  "employee: Nikos"). Stored once.
- **Sensitive** facts are collapsed ("Sensitive · tap to show") until tapped, every time the profile is opened.
  Health facts are sensitive by default.
- Person page sections (in order): header · upcoming date (F-004) · **Facts** (pinned first) · **Important people** ·
  Notes.

**Out (later):**
- Fact attachments/photos, fact history.
- Searching people by fact contents (could come later with a privacy review).
- Auto-creating a Person from a free-text important person (later: "Add Marco to Kinlines").

## UX
- **Facts section:** list of `FactCard`s (type icon + type label, title if any, text; pin icon if pinned; sensitive
  ones collapsed). "Add fact" button (`btn-add-fact`). Tap a card → edit sheet. Long-press / menu → Pin, Delete.
- **Fact editor (bottom sheet):** type picker (chips with icons), title (optional), text (multi-line, required),
  switches "Pin to top" and "Sensitive". Save / Delete.
- **Important people section:** rows "Relation · Name" with the person's avatar (in-app link, tappable → their
  profile) or an initials avatar for free-text names. "Add important person" (`btn-add-link`).
- **Link editor (bottom sheet):** relation picker; "Who?" = search field over people in the app **or** "Use the
  name …" for free text; notes (optional). A person can't be linked to themselves.
- **Undo:** deleting a fact or a link shows a snackbar with Undo.
- Empty sections show one line of guidance + the add button ("Add something they told you").

## Data
- `Fact` (data-model.md): `id`, `person_id`, `type`, `title?`, `body`, `pinned`, timestamps. **Add `sensitive`
  (bool).** Types (fixed list, localized): nickname, inside_joke, occupation, education, dream, fear, hope, habit, like,
  dislike, health, important_info, other.
- `PersonLink`: `id`, `person_id`, `related_person_id?`, `name?`, `relation`, `notes?`, timestamps. Relations:
  partner, parent, child, sibling, friend, colleague, boss, **employee** (added: reverse of boss), pet, other.
- Schema v3: tables `facts`, `person_links`, migration + tests (F-004 adds v4).

## Business rules
New (Draft): BR-FACT-01…04, BR-LINK-01…04 (see `business-rules.md`). Existing: BR-REM-03, BR-DATA-01.

## Acceptance criteria
- [x] **AC1** — Given a person, when the user adds a fact with a type and text, then it appears in the Facts section
  with its type icon and label. (BR-FACT-01)
- [x] **AC2** — Given the fact editor, then Save is disabled while the text is empty or only spaces. (BR-FACT-01)
- [x] **AC3** — Given several facts, then pinned facts are listed first, then the others grouped by type in the fixed
  type order, newest first within a type. (BR-FACT-02)
- [x] **AC4** — Given a fact marked sensitive, when the profile opens, then its title and text are hidden behind
  "Sensitive · tap to show"; tapping reveals it until the user leaves the profile. Screen readers also don't read the
  hidden text. (BR-FACT-03)
- [x] **AC5** — Given a new fact of type Health, then "Sensitive" is on by default (the user may turn it off).
  (BR-FACT-03)
- [x] **AC6** — Given a fact, when the user edits or deletes it, then the change shows immediately; delete offers Undo.
- [x] **AC7** — Given a person, when the user adds an important person by picking someone in the app with relation
  "sibling", then it appears on both profiles ("Sibling · Maria" / "Sibling · Eleni"), and tapping the row opens the
  other profile. (BR-LINK-01, BR-LINK-02)
- [x] **AC8** — Given relation "boss" from Nikos to Anna, then Anna's profile shows "Employee · Nikos"; parent ↔ child
  likewise. (BR-LINK-02)
- [x] **AC9** — Given the link editor, when the user types a name that is not in the app and chooses "Use the name
  'Marco'", then the link is saved with the free-text name and shown only on this profile. (BR-LINK-01)
- [x] **AC10** — The person can't pick themselves; the same person + relation can't be added twice. (BR-LINK-03)
- [x] **AC11** — Given a link to a person who is later deleted, then the link disappears from the other profile, and
  comes back if the deletion is undone. Archived people still show (marked "Archived"). (BR-LINK-04)
- [x] **AC12** — Facts, notes and names never appear in logs. (CLAUDE.md rule 9)
- [x] **AC13** — New screens and sheets meet ADR-0013 in light/dark and at 200% text; fact types and relations are
  readable as text (not icon-only); Greek text works.

## Test plan
- Unit: fact ordering, validation, sensitive default; relation reversal table; link validation (self, duplicates).
- Repository (drift, in-memory): facts CRUD + soft delete/undo; links both directions; links hidden when the other
  person is deleted; schema v3 migration test with data (v2 people survive).
- Widget: Facts and Important people sections, both editors, sensitive reveal; one test per AC;
  `expectMeetsA11yGuidelines`.
- Golden: `FactCard` (normal, pinned, sensitive collapsed), light/dark/2×.
- E2E: `e2e/maestro/facts_and_links.yaml`.
- Manual QA: `docs/qa/F-003.md`.

## Implementation notes
- Features `facts/` and `important_people/`. Schema v3 (`facts`, `person_links`) with a v2→v3 data migration test.
- Links are stored once; `entriesFor()` derives each profile's rows (reverse relation for the other side). The
  repository query hides links whose owner or related person is deleted and re-emits when people change.
- Editing a reversed entry stores the relation turned back (`LinksController.update`), so both sides stay consistent.
- Sensitive reveal state lives in `FactCard` (widget state), so it resets when the profile is left (never stored).
- AC12: no logging added; facts are never passed to `AppLogger`.

## Decisions (owner, 2026-11-23)
- Links to people in the app show on both profiles (reverse relation derived, stored once).
- Facts can be marked sensitive (collapsed until tapped); Health is sensitive by default.
