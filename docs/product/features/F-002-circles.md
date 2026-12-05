# F-002 — Circles

- **Status:** Done (2026-11-23)
- **Milestone:** M1 (built **before** F-001, which needs circles to exist)
- **Personas:** P1 (many circles, custom ones like "Dance"), P3 (good defaults, zero setup)
- **Related:** ADR-0003, ADR-0010 (accent hues), ADR-0014 (localized default names), BR-CIRCLE-*, F-001

## Problem / user story
As P1, I want my people grouped into circles (Close Friends, Family, Business, my dance crowd…) so that I can see
and treat each kind of relationship differently.
As P3, I want sensible circles ready on first launch so that I can add people without any setup.

## Scope
**In:**
- Default circles seeded on first launch (localized names, one accent color each).
- Circles screen (from Settings): list in user order; **create custom circles with a name and a color of the
  user's choice**, rename, recolor, reorder (drag), delete. Any circle (default or custom) can be changed.
- Delete a circle that has people → choose the circle to move them to (BR-CIRCLE-02).
- Circle color = one of the 8 design-system accent hues (`AccentHue`).
- `CircleChip` used wherever a circle is shown (F-001 list, filters, person form).

**Out (later):**
- Communication goals per circle (M5, F-008). The circle detail screen leaves room for them.
- Circle icons (the `icon` column stays nullable and unused in M1).
- A person in several circles / tags (BR-CIRCLE-01).

## UX
Settings → **Circles**:
- List of circles: drag handle, `CircleChip` (name + color), people count, overflow menu (Rename, Change color, Delete).
- "**New circle**" button (`AppButton` secondary) → bottom sheet: name field + 8 color swatches (radio group, each
  with a semantics label like "Rose"), Save.
- Rename / Change color reuse the same sheet, prefilled.
- Delete a circle **with no people** → deleted immediately, **Undo** snackbar.
- Delete a circle **with people** → dialog: "Move N people to…" + circle picker (defaults to the first other circle)
  → Move & delete. Undo snackbar restores both the circle and the memberships.
- The last remaining circle has Delete disabled, with an explanation (BR-CIRCLE-04).
- Reordering is saved immediately and drives the order everywhere (filters, pickers).

## Data
- `Circle` (data-model.md): `id`, `name`, `color_token`, `icon?`, `sort_order`, `is_default`, timestamps,
  `deleted_at`.
- **Change proposed:** add `default_key?` (`close_friends`, `friends`, …). Untouched default circles store
  `name = NULL` and show the localized name for `default_key` (so they appear in Greek when the language changes).
  Renaming sets `name`, which then wins. `color_token` stores the `AccentHue` name (`rose`, `sky`, …).
- First version of `shared/db/schema.sql` (circles + people), drift schema version 1, migration test baseline.

Default circles (order, hue):
| key | English name | hue |
|---|---|---|
| close_friends | Close Friends | violet |
| friends | Friends | sky |
| family | Family | rose |
| romantic | Romantic | magenta |
| flirts | Flirts | orange |
| business | Business | amber |
| acquaintances | Acquaintances | teal |
(`mint` is left for the user's first custom circle.)

## Business rules
Existing: BR-CIRCLE-01, BR-CIRCLE-02, BR-DATA-01. New (Draft): BR-CIRCLE-03 … BR-CIRCLE-07 (see `business-rules.md`).

## Acceptance criteria
- [x] **AC1** — Given a fresh install, when the app starts the first time, then the 7 default circles exist in the
  order and colors above, with names in the app language. (BR-CIRCLE-05)
- [x] **AC2** — Given the defaults were seeded and the user deleted one, when the app restarts, then it is **not**
  re-created. (BR-CIRCLE-05)
- [x] **AC3** — Given the Circles screen, when the user creates a circle with a name and a color, then it appears
  **last** in the list with that color. (BR-CIRCLE-06)
- [x] **AC4** — Given a circle named "Friends" exists, when the user creates or renames another circle to
  " friends " (any case, surrounding spaces), then Save is blocked with "A circle with this name already exists".
  Empty / whitespace-only names are blocked too. (BR-CIRCLE-03)
- [x] **AC5** — Given a default circle, when the user renames it, then the new name is shown everywhere and no longer
  follows the app language. (BR-CIRCLE-07)
- [x] **AC6** — Given a circle, when the user changes its color, then every `CircleChip` for that circle updates.
- [x] **AC7** — Given circles A, B, C, when the user drags C above A, then the order C, A, B is saved and used by
  every circle list, filter and picker, also after restart. (BR-CIRCLE-06)
- [x] **AC8** — Given a circle with no people, when the user deletes it, then it disappears and an Undo snackbar
  restores it (same name, color, position).
- [x] **AC9** — Given a circle with N > 0 people, when the user deletes it, then they must pick a target circle;
  after confirming, all N people are in the target circle and the circle is gone. Undo restores the circle and moves
  the same N people back. (BR-CIRCLE-02)
- [x] **AC10** — Given only one circle is left, then Delete is disabled and explains why. (BR-CIRCLE-04)
- [x] **AC11** — The Circles screen and sheets meet ADR-0013 (tap targets, labels, contrast; color swatches have
  names, not color alone) in light, dark and 200% text.

## Test plan
- Unit (domain): name validation/normalization, uniqueness, ordering, delete-with-move rules (BR-CIRCLE-03…07).
- Repository (drift, in-memory): seeding once, soft delete + undo, move people on delete in one transaction,
  sort_order persistence; migration test baseline v1.
- Widget: Circles screen and sheet, one test per AC, `expectMeetsA11yGuidelines`.
- E2E: `e2e/maestro/circles_manage.yaml` (create, rename, reorder, delete with move).
- Manual QA: `docs/qa/F-002.md`.

## Implementation notes
- Domain: `features/circles/domain` (`circle_rules.dart` = BR-CIRCLE-03…07). Data: `DriftCirclesRepository`
  (schema v2, seeding in the migration's `onCreate`/`from1To2`). UI: Settings → Circles.
- Reordering also works without dragging (menu "Move up/down" + screen-reader custom actions, WCAG 2.5.7).
- Name uniqueness is checked against **display** names in the UI layer (defaults are localized), not in SQL.

## Decisions (owner, 2026-11-23)
- Default circles, order and colors: approved as listed.
- Users can add their own circles and choose the color (AC3, AC6). Several circles may share a color.

## Change (F-020, 2026-12-05)
A circle can also be **turned off** (hidden, its people show without a circle, BR-CIRCLE-08) or **paused** (no goals or
reminders for its people, BR-CIRCLE-09) from its ⋮ menu. Delete now also needs another circle that's on.
