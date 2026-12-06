# F-001 — People: add, edit, list, search, archive, delete

- **Status:** Done (2026-11-23)
- **Milestone:** M1 (after F-002)
- **Personas:** P1 (hundreds of people, needs fast search), P3 (adds a few people quickly)
- **Related:** ADR-0003, ADR-0009, ADR-0013, ADR-0014, BR-PERSON-*, BR-CIRCLE-01, BR-DATA-01, F-002

## Problem / user story
As P1, I want to add the people in my life with their circle and find any of them in seconds, so that I can start
keeping track of my relationships.

## Scope
**In:**
- Add / edit a person: first name (required), last name, nickname (display name), circle (required), notes.
- **Favorites:** star a person; favorites are pinned at the top of the list and have their own filter.
- People screen: all active people, A–Z, circle filter chips, search.
- Person screen (M1 version): avatar, name, circle chip, notes, Edit, Archive, Delete. Later milestones add facts,
  dates and interactions to this screen.
- Archive / unarchive (hidden from lists, kept). Delete (soft, with Undo).
- Navigation shell for M1: bottom navigation **People · Settings** (Reach out becomes the home tab in M5,
  Upcoming arrives with M2/M4; no placeholder tabs).
- Fake seed data in the **dev** flavor only (generated names, never real people; environments.md).

**Out (later):**
- Sections per circle (decided: one A–Z list + filters).
- Photos (needs an image-picker package + ADR), birthday & important dates (M2), facts (M2),
  contact methods and phone-contact import (M6), quick actions (M6), statuses/goals (M5).
- Bulk actions (multi-select move/archive).

## UX
- **People tab:** search field at the top, row of filter chips ("All", "★ Favorites", then each circle in circle
  order; single-select), then the list: a "Favorites" group at the top, then everyone else A–Z. Each row (`PersonTile`, new design-system component): `PersonAvatar` (initials,
  circle ring), display label, circle name in small muted text. Tap → Person screen.
- **Add:** "+" button (FAB, `btn-add-person`) → Add person screen: First name, Last name, Nickname, Circle
  (chip picker, preselected = current filter or the first circle), Notes (multi-line). Save → lands on the new
  person's screen (ux-flows Flow 3).
- **Edit:** same form, prefilled. Leaving with unsaved changes asks "Discard changes?".
- **Favorite:** star toggle in the Person screen app bar (`btn-favorite`, announces "Add to favorites" /
  "Remove from favorites" and its on/off state). Favorites show a small star in their row.
- **Archive:** Person screen menu → Archive → back to the list, snackbar with Undo. Archived people are reachable
  via a filter "Archived" at the end of the filter row; the Person screen of an archived person shows "Unarchive".
- **Delete:** Person screen menu → Delete → back to the list, snackbar "Deleted · Undo" (undo instead of confirm,
  principles.md; data purged after 30 days, BR-DATA-01).
- **Empty states** (`EmptyState`, new component): no people yet → "Add your first person" + button; search with no
  results → "No one matches “…”"; empty circle filter → "No one in Family yet".
- Long lists scroll smoothly with 1,000 people.

## Data
- `Person` (data-model.md), M1 subset: `id`, `circle_id`, `first_name`, `last_name?`, `display_name?`, `notes?`,
  `is_favorite`, `archived_at?`, timestamps, `deleted_at`. Other columns (`photo_path`, `birthday`,
  `phone_contact_id`) are created now but unused until their milestones.
- **Change proposed:** add `search_key` (stored, derived): the normalized form of first + last + display name used
  for search and sorting (BR-PERSON-04). Kept in sync by the repository on every write.

## Business rules
New (Draft): BR-PERSON-01 … BR-PERSON-07 (see `business-rules.md`). Existing: BR-CIRCLE-01, BR-DATA-01, BR-GOAL-06.

## Acceptance criteria
- [x] **AC1** — Given the Add person screen, when the user enters a first name and picks a circle and saves, then
  the person appears in the People list in that circle. (BR-PERSON-01, BR-CIRCLE-01)
- [x] **AC2** — Given the first name is empty or only spaces, then Save is disabled and the field explains why.
  Names are saved trimmed. (BR-PERSON-01)
- [x] **AC3** — Given a person with nickname "Lena" (first name "Eleni"), then lists and the Person screen show
  "Lena"; without a nickname they show "Eleni Papa". (BR-PERSON-02)
- [x] **AC4** — Given people "Zoe", "ana", "Ádám", "Ελένη", when the People list loads, then they are sorted
  alphabetically ignoring case and accents (Latin before Greek). (BR-PERSON-03)
- [x] **AC5** — Given "Ελένη Παππά" exists, when the user searches "ελενη", "ΕΛΕΝΗ", "pap" (no match), "παπ", then
  results are: match, match, none, match. Search matches first, last and nickname, ignores case and accents, and
  updates as the user types. (BR-PERSON-04)
- [x] **AC6** — Given a circle filter is selected, then only that circle's people are listed; search applies within
  the filter.
- [x] **AC7** — Given an existing person, when the user edits any field and saves, then the change is shown
  everywhere immediately (reactive), and survives an app restart.
- [x] **AC8** — Given unsaved changes in the form, when the user goes back, then they are asked to discard or keep
  editing.
- [x] **AC9** — Given a person, when the user archives them, then they disappear from the default list and from
  search, appear under "Archived", and Undo / Unarchive restores them. (BR-PERSON-05, BR-GOAL-06)
- [x] **AC10** — Given a person, when the user deletes them, then they disappear everywhere; Undo within the snackbar
  restores them completely. (BR-PERSON-06, BR-DATA-01)
- [x] **AC11** — Given no people, then the People tab shows the "Add your first person" empty state; the button opens
  Add person.
- [x] **AC12** — Two people may have the same name; both are kept and listed. (BR-PERSON-01)
- [x] **AC13** — Names, nicknames and notes never appear in logs. (CLAUDE.md rule 9)
- [x] **AC14** — All F-001 screens meet ADR-0013 (tap targets, labels, contrast, 200% text without clipping) in
  light and dark, and work with Greek text.
- [x] **AC15** — The dev flavor can seed ~200 fake people for testing; the prod flavor never seeds people.
- [x] **AC16** — Given a person, when the user stars them, then they move to the Favorites group at the top of
  the list (A–Z within it) and appear under the "★ Favorites" filter; unstarring moves them back. Archiving keeps
  the star but hides them like any archived person. (BR-PERSON-07)
- [x] **AC17** — (Updated by F-004 AC11: People · Upcoming · Settings.) The bottom navigation shows exactly People and Settings; People is the start tab, and Settings
  contains "Circles" (F-002).

## Test plan
- Unit (domain): validation, display label, normalization/sort key, search matching (Greek + Latin cases),
  archive/delete rules. Test names reference BR-PERSON-*.
- Repository (drift, in-memory): CRUD, reactive streams, search/sort queries, archive filter, soft delete + undo,
  `search_key` kept in sync.
- Widget: People list (filters, search, empty states), Person form (validation, discard prompt), Person screen
  (archive, delete + undo). One test per AC, `expectMeetsA11yGuidelines`.
- Golden: `PersonTile`, `EmptyState` (light, dark, 2×).
- Performance smoke: list with 1,000 people builds and scrolls without jank (widget test frame timing).
- E2E: `e2e/maestro/add_person.yaml`, `e2e/maestro/search_person.yaml`.
- Manual QA: `docs/qa/F-001.md`.

## Implementation notes
- Domain: `features/people/domain/person_rules.dart` (BR-PERSON-01…08). Data: `DriftPeopleRepository` filters and
  searches in SQL on `search_key` (word-start `LIKE`, wildcards escaped) and sorts with the domain comparator.
- UI: People tab (search, filter chips, favorites section, empty states), person page, add/edit form with discard
  prompt. Routes `/people/new`, `/people/:id`, `/people/:id/edit`.
- AC13: no code path logs people data; `AppLogger` is only used in `bootstrap()` (flavor name). Reviewed in PR.
- AC15: Settings → Developer → "Add 200 fake people" (dev flavor only), names generated from `fake_people_seed.dart`.
- Forms validate the fields **when Save is tapped**, not values captured at build time (found by AC7's test).

## Decisions (owner, 2026-11-23)
- Layout: one A–Z list with circle filter chips (not sections per circle).
- Navigation during M1: People · Settings only.
- Favorites: in M1 (AC16).

## Change 1 (owner, 2026-12-06)
Every People filter chip shows a count: "All (45)", "Favorites (6)", "Friends (20)", "Archived (3)" (BR-PERSON-08).
A paused circle reads "Friends (20) · paused".
- [x] **AC18** — Chips show their counts; archived people count only under Archived; searching doesn't change them.
- [x] **AC19** — With no favorites, the Favorites chip sits just before Archived (BR-PERSON-08).

## Change 2 (owner, phone check 2026-12-06)
- **A–Z bar** (BR-PERSON-09): on the People list when sorted A–Z, and on the person picker (now A–Z, BR-INT-07). Tap or
  drag along it: the letter shows big next to the finger and that letter's first person comes to the top. Favorites
  stay on top, outside the bar's letters. Letters are the names' first letters without accents, Latin then Greek; `#`
  for digits and symbols. Built in the app (`LetterBar` + `LetteredListView`), no new package.
- [x] **AC20** — 104 people A–Z: dragging to "M" shows a big M and brings "Ma" to the top; no bar with "Longest since
  contact"; TalkBack reads "Jump to letter, A" and swipe up moves to B.
