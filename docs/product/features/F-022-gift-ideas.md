# F-022 — Gift ideas

- **Status:** Draft (for owner review)
- **Milestone:** M10 (phone polish pass, finding #23)
- **Personas:** P1 (birthdays of close friends and family)
- **Related:** F-003 (facts: `like` facts are the person's interests), F-004 (birthdays), BR-DATA-01, BR-FU-05
  (privacy pattern); new BR-GIFT-01..04 (Draft)

## Problem / user story
As P1, when an idea for someone's present comes to mind I want to note it on their profile, tick it off once I've given
it (so I don't give it twice), and when I'm stuck, see ideas I've noted for anyone, the ones that fit this person's
interests first.

## Scope
**In:**
- A **Gift ideas** section on the profile (after facts): open ideas first (newest first), each with a **Given**
  checkbox. Ticking it moves the idea to **Given** (collapsed, with the day it was ticked); unticking brings it back.
- Add: a text field (one line, up to 200 characters) + Add. Edit and delete (with Undo) from the idea's menu.
- **Suggestions while adding** (owner, 2026-12-03): under the field, up to 5 ideas from the **pool**:
  - the pool = every gift idea noted for **anyone** (open or given), one per distinct text, except ideas this person
    already has;
  - **ranking:** first the ones that **match this person's interests** (their `like` facts: they share a word, after
    the same normalising as search: accents, case, symbols), then the newest;
  - typing filters the pool by the text so far;
  - tapping a suggestion fills the field (the user can still change it before Add). It **copies** the text; the other
    person's idea stays theirs.
  - Matching is simple word overlap on the phone, no AI and nothing leaves the device.
- Given ideas count as history: "Given 2026-05-12" (from the tick day).
- Backup and restore include gift ideas; delete all data removes them.

**Out:** prices, links, photos, shops; linking an idea to a specific birthday; gift ideas in notifications (never: they're
private, BR-GIFT-04); AI suggestions (later, M11 might help).

## UX
- Section `section-gift-ideas`, field `field-gift-idea`, `btn-add-gift-idea`, suggestions `gift-suggestion-<n>`,
  idea rows `gift-idea-<id>` with checkbox `gift-given-<id>` and menu `gift-menu-<id>`, history toggle
  `btn-gift-history`.
- A matching suggestion shows a small "Fits their interests" label (icon + text) so it's clear why it's first.
- Empty state: "No gift ideas yet. Note one whenever it comes to mind."

## Data
New table `gift_ideas` (schema v15 or v16, whichever comes first): `id`, `person_id`, `text`, `given_on?` (local
day), `created_at`, `updated_at`, `deleted_at?`.

## Business rules (Draft)
- **BR-GIFT-01**: A gift idea has a non-empty trimmed text (≤ 200); `given_on` NULL = open, else given on that day.
- **BR-GIFT-02**: The profile lists open ideas newest first, then Given (collapsed) by given day, newest first.
- **BR-GIFT-03**: Suggestions for person P: all non-deleted ideas of other people, de-duplicated by normalised text,
  minus texts P already has; filtered by the typed text (normalised "contains"); ranked by whether they share a word
  (≥ 3 letters) with P's `like` facts, then newest; at most 5.
- **BR-GIFT-04**: Gift ideas are private: never in notifications, logs or search outside the profile.

## Acceptance criteria
- [ ] **AC1** — Add "Hiking boots" → it shows under Gift ideas; ticking Given moves it to the history with today's day;
  unticking brings it back. (BR-GIFT-01/02)
- [ ] **AC2** — Ann likes "hiking"; Bob has the idea "Hiking boots", Cleo has "Board game". Adding for Ann shows
  "Hiking boots" first, labelled "Fits their interests". (BR-GIFT-03)
- [ ] **AC3** — Typing "bo" shows only ideas containing "bo" (accents ignored). Tapping one fills the field; Bob's idea
  is unchanged. (BR-GIFT-03)
- [ ] **AC4** — Delete has Undo; backup round-trip keeps ideas and given days. (BR-DATA-01)
- [ ] **AC5** — Nothing about gift ideas appears in notifications or logs. (BR-GIFT-04)
- [ ] **AC6** — ADR-0013: TalkBack, 200% text, light/dark, Greek.

## Test plan
- Unit: validation, ordering, suggestion ranking (normalising, the 3-letter rule, de-duplication, cap of 5).
- Repository + migration data test. Widget: add / tick / untick / history / suggestions; a11y + 200%.

## Open questions (owner)
1. Interests = `like` facts only, or also `hope` and `dream` (proposed: `like` + `hope`)?
2. Should the birthday row in Upcoming show "2 gift ideas" as a hint (proposed: yes, count only, no text)?
