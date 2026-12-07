# F-022 — Gift ideas

- **Status:** Done (phone checks passed 2026-12-07)
- **Milestone:** M10 (phone polish pass, finding #23)
- **Personas:** P1 (birthdays of close friends and family)
- **Related:** F-003 (facts: `like` facts are the person's interests), F-004 (birthdays), BR-DATA-01, BR-FU-05
  (privacy pattern); BR-GIFT-01..04

## Problem / user story
As P1, when an idea for someone's present comes to mind I want to note it on their profile, tick it off once I've given
it (so I don't give it twice), and when I'm stuck, see ideas I've noted for anyone, the ones that fit this person's
interests first.

## Scope
**In:**
- A **Gift ideas** section on the profile (after facts): open ideas first (newest first), each with a **Given**
  checkbox. Ticking it moves the idea to **Given** (collapsed, with the day it was ticked); unticking brings it back.
- Add: a text field (one line, up to 200 characters) + Add. Edit and delete (with Undo) from the idea's menu.
- **Suggestions while adding** (owner, 2026-12-03): the field opens a **dropdown with every idea in the pool**
  (scrollable, no cap):
  - the pool = every gift idea noted for **anyone** (open or given), one per distinct text, except ideas this person
    already has;
  - **order:** first the ones that **match this person's interests** (their `like` and `hope` facts share a word with
    the idea, after the same normalising as search: accents, case, symbols) under "Fits their interests", then all the
    others under "Other ideas"; newest first in each group;
  - typing filters the list by the text so far; an empty pool shows no dropdown;
  - tapping a suggestion fills the field (the user can still change it before Add). It **copies** the text; the other
    person's idea stays theirs.
  - Matching is simple word overlap on the phone, no AI and nothing leaves the device.
- Given ideas count as history: "Given 2026-05-12" (from the tick day).
- The birthday row in Upcoming shows a count hint, e.g. "2 gift ideas" (count only, never the text).
- Backup and restore include gift ideas; delete all data removes them.

**Out:** prices, links, photos, shops; linking an idea to a specific birthday; gift ideas in notifications (never: they're
private, BR-GIFT-04); AI suggestions (later, M11 might help).

## UX
- Section `section-gift-ideas`, field `field-gift-idea`, `btn-add-gift-idea`, dropdown `gift-suggestions` with rows `gift-suggestion-<n>`,
  idea rows `gift-idea-<id>` with checkbox `gift-given-<id>` and menu `gift-menu-<id>`, history toggle
  `btn-gift-history`.
- The group headers ("Fits their interests" with an icon, "Other ideas") make clear why some come first. At 200% text
  the dropdown scrolls and never covers the Add button.
- Empty state: "No gift ideas yet. Note one whenever it comes to mind."

## Data
New table `gift_ideas` (schema v16): `id`, `person_id`, `text`, `given_on?` (local
day), `created_at`, `updated_at`, `deleted_at?`.

## Business rules (Approved, owner 2026-12-03)
- **BR-GIFT-01**: A gift idea has a non-empty trimmed text (≤ 200); `given_on` NULL = open, else given on that day.
- **BR-GIFT-02**: The profile lists open ideas newest first, then Given (collapsed) by given day, newest first.
- **BR-GIFT-03**: Suggestions for person P: all non-deleted ideas of other people, de-duplicated by normalised text,
  minus texts P already has; filtered by the typed text (normalised "contains"); the ones sharing a word (≥ 3 letters)
  with P's `like` or `hope` facts first, then the rest; newest first in each group; no cap.
- **BR-GIFT-04**: Gift ideas are private: never in notifications, logs or search outside the profile.

## Acceptance criteria
- [x] **AC1** — Add "Hiking boots" → it shows under Gift ideas; ticking Given moves it to the history with today's day;
  unticking brings it back. (BR-GIFT-01/02)
- [x] **AC2** — Ann likes "hiking"; Bob has the idea "Hiking boots", Cleo has "Board game". Adding for Ann opens a
  dropdown with "Hiking boots" under "Fits their interests" and "Board game" under "Other ideas". With 30 ideas in the
  pool, all 30 can be scrolled to. (BR-GIFT-03)
- [x] **AC3** — Typing "bo" shows only ideas containing "bo" (accents ignored). Tapping one fills the field; Bob's idea
  is unchanged. (BR-GIFT-03)
- [x] **AC4** — Delete has Undo; backup round-trip keeps ideas and given days. (BR-DATA-01)
- [x] **AC5** — Nothing about gift ideas appears in notifications or logs. (BR-GIFT-04)
- [x] **AC6** — ADR-0013: TalkBack, 200% text, light/dark, Greek. (Phone 2026-12-07: TalkBack said "collapsed" on an
  open "Given (n)"; fixed: the button reports its open state, widget-tested.)

## Test plan
- Unit: validation, ordering, suggestion ranking (normalising, the 3-letter rule, de-duplication, no cap).
- Repository + migration data test. Widget: add / tick / untick / history / suggestions; a11y + 200%.

## Decisions (owner, 2026-12-03)
- Interests = `like` + `hope` facts. A dropdown with all the ideas (no cap). Upcoming birthdays show only the count of
  gift ideas.

## Implementation notes
- **Add / edit in a sheet** (like facts and dates) instead of a field on the profile: `btn-add-gift-idea` opens the
  sheet with `field-gift-idea`, Save (`btn-save-gift-idea`) right under it, and the suggestions below Save as part of
  the sheet's scroll. So the list is never an overlay, never covers Save at 200% text, and the keyboard and the list
  fit together on a phone. Editing uses the same sheet without suggestions.
- Interests = the `like` and `hope` facts' text and title. Matching is by whole words after normalising, with no
  stemming: Greek inflections ("χορός" / "χορού") don't match (BR-GIFT-03). A later change could match on a shared
  word start.
- The pool leaves out ideas of deleted people (they come back with the person's Undo).
- The Upcoming count is open ideas only ("2 gift ideas" on the birthday line); given ones are history.

## Change 1 (owner, phone check 2026-12-06)
- **When it was given:** a given idea's ⋮ has **Change given date** (`gift-given-date-<id>`): a date picker up to today
  (no future days). Ticking Given still uses today; this corrects it to the real day (BR-GIFT-01).
- [x] **AC7** — Given on Dec 5 → Change given date → Dec 1 → "Given Dec 1, 2026"; future days can't be picked; open ideas
  have no such item.
