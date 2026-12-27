# F-026 — Appearance and colour themes

- **Status:** Done (owner phone check on the A55, 2026-12-27; built 2026-12-22, round 3 with the coloured bottom bar
  kept; shipped in 0.2.0). Greek theme names go to the Greek wording round of a later version.
- **Milestone:** M10 (phone polish pass, [device-polish #22](../../qa/device-polish.md))
- **Personas:** P1, P3, the owner (which themes people prefer)
- **Related:** ADR-0010 (tokens), ADR-0013 (contrast), ADR-0029 (colour themes in the tokens), ADR-0014, ADR-0015
  (settings), F-017 (usage counts, "Themes (device-polish #22)"), F-013 (backup), BR-THEME-*, BR-USAGE-01/03

## Problem / user story
As a user, I want to choose light or dark (or follow my phone) and a colour I like, so that the app feels like
mine and is comfortable to read at night.
As the owner, I want to learn which appearance and colours people choose, counted on the phone like the rest of
F-017, so that I know which ones to keep and which default to ship.

## Scope
**In:**
- **Appearance:** Light / Dark / System (follows the phone). Default System, as before.
- **Colour themes**, each with a light and a dark variant that passes ADR-0013's contrast rules (owner, 2026-12-22,
  after three rounds on the phone: "clearly different looks, not only another accent"):

  | Id | Name | Light | Dark |
  |---|---|---|---|
  | `periwinkle` | Periwinkle (default) | today's look | today's look |
  | `sand` | Sand | strong beige paper, cream cards, brown ink, brown bottom bar | warm dark brown |
  | `sky` | Sky | clear light blue, navy ink and bar | deep navy |
  | `sage` | Sage | garden green, forest ink and bar | forest green |
  | `rose` | Rose | pink, wine-red ink and bar | deep plum |
  | `cocoa` | Cocoa | latte, espresso ink and bar | espresso |
  | `night` | Night | lilac, the logo's purple ink and bar | deep violet |

- A theme sets the surfaces (page, cards, raised and highest surfaces, text, secondary text, outlines, dividers),
  the brand colours (primary: links, focus; its container: selected chips, avatars; the main button's gradient) and
  the **bottom bar** (owner, 2026-12-22: "keep the coloured bar"). In light variants the bar is the theme's ink colour
  with light labels; in dark variants a deep tinted shade.
- **Circle colours and status colours keep their hue in every theme** (Family is always rose, Overdue always
  red-orange); a theme may use a deeper or lighter shade of them so they stay readable on its surfaces. Status is
  always colour + icon + text.
- Both choices are saved on the phone, applied at once (no restart) and used from the first frame on the next start.
- Both are counted as **settings changed** in Your usage (F-017), and the usage report also carries the current two
  choices (owner, 2026-12-22): see Usage report.
- The app icon, the store graphics and the store screenshots don't change (default theme).

**Out:**
- A user-made colour, Material You / wallpaper colours, a different icon per theme, a coloured app bar.
- A theme per circle or per person (circle colours already exist, F-002).

## UX
- Settings gets a row **Appearance** (icon `palette_outlined`, test id `settings-appearance`) right after Language
  (owner, 2026-12-22); its (i) dialog shows the current choice ("Now: System · Sand").
- **Appearance** (`screen-appearance`):
  1. **Light or dark**: Light / Dark / System as a tick list like Language (`appearance-mode-light|dark|system`),
     "System follows your phone's setting." under it. A segmented control was drafted, but three segments clip at
     200% text ("Σύστημα").
  2. **Colours**: one row per theme (`color-theme-<id>`): a round swatch (its light and dark page colour, ringed
     in its primary; decorative), its name, a tick on the chosen one; "The app icon stays the same." under it.
- Tapping a choice applies it at once: the whole app, this screen included, changes (Material's theme animation).
  Tapping the chosen one does nothing (and counts nothing).
- Screen readers: rows read their name and "selected" (ListTile.selected).
- The tour (F-014) uses the chosen theme.

## Data
- New `AppSetting` keys (no schema change): `theme_mode` (`light` | `dark`; absent = System) and `color_theme`
  (a theme id from the table except `periwinkle`; absent = the default). An unknown value (a backup from a newer
  version) reads as the default.
- Ordinary settings: in backups, restored only with **Settings** ticked (BR-BACKUP-05).
- New usage keys (F-017, fixed list): `setting.appearance`, `setting.color_theme`.

## Usage report (owner, 2026-12-22)
- The report gains `"prefs": {"appearance": "system" | "light" | "dark", "colors": "<theme id>"}`: the choice when
  the report is made. This is **format 2**; nothing else changes. "system" stays "system": the phone's own setting
  is never sent.
- The readable summary says it too ("Appearance: System · Colours: Sand"); Show the exact data shows the JSON.
- The usage server accepts format 1 (older apps, no `prefs`) and format 2 (`prefs` required, `appearance` from the
  list, `colors` a short lowercase word, nothing else). **Deploy the server before releasing an app with format 2**,
  or its reports are refused.
- Store answers: same category (App activity → App interactions); the store forms don't change.

## Business rules (see business-rules.md)
BR-THEME-01 … BR-THEME-03; BR-USAGE-01 and BR-USAGE-03 amended.

## Acceptance criteria
- [x] **AC1** — Fresh install: Appearance shows System and the default colours; the app follows the phone's
  light / dark setting, also when it changes while the app is open. (BR-THEME-01)
- [x] **AC2** — Picking Dark turns the whole app dark at once; after a restart the first frame is already dark.
  (BR-THEME-01)
- [x] **AC3** — Picking each colour theme changes the page, cards, text, bottom bar, chips, avatars, links and the
  main button at once, in light and dark; circle and status colours keep their hue. (BR-THEME-02)
- [x] **AC4** — The contrast test checks every theme × light / dark: text and secondary text on every surface,
  primary, containers, outlines, the bottom bar, error, every status and circle colour on the theme's surfaces, and
  white on the gradient. (BR-THEME-02)
- [x] **AC5** — Changing the appearance twice and the colours twice counts `setting.appearance: 2` and
  `setting.color_theme: 2`. (BR-THEME-03)
- [x] **AC5b** — The report is format 2 with `"prefs"`; the readable summary has "Appearance: System · Colours:
  Periwinkle"; the server refuses an unknown appearance, a bad theme key, an extra `prefs` field, format 2 without
  `prefs` and format 1 with it, and still accepts format 1. (BR-THEME-03, BR-USAGE-03)
- [x] **AC6** — An unknown `color_theme` value gives the default. The two keys travel with Settings in a backup
  (BR-BACKUP-05, unchanged code path).
- [x] **AC7** — The Appearance screen meets the a11y guidelines in every theme, light and dark; Greek at 200% text
  without errors.
- [x] **AC8** — On the A55: every theme in light and dark, System following the phone, restart in the chosen theme,
  TalkBack (docs/qa/F-026.md).

## Test plan
- Unit: report format 2 contract (`usage_report_test.dart`); contrast over every theme (`contrast_test.dart`).
- Widget: `appearance_feature_test.dart` (AC1–AC3, AC5–AC7); `usage_send_feature_test.dart` (AC5b).
- Server: `validate.test.ts` (format 1 and 2, `prefs` refusals).
- Manual QA: `docs/qa/F-026.md` on the A55.

## Decisions (owner, 2026-12-22)
- Usage report: counts and the current choice (format 2).
- Themes must look clearly different: they set the surfaces, the bottom bar and their own shades of the circle and
  status colours. Round 1 (accent only) and round 2 (pale tints) were too alike; round 3 kept, all seven themes.
- Coloured bottom bar: kept.
- Appearance row right after Language; the option is labelled **System**.

## Open questions
- Greek theme names (working: Μωβ-μπλε, Άμμος, Ουρανός, Φασκόμηλο, Ροζ, Κακάο, Νύχτα): owner review, with the Greek
  wording round that follows user feedback (docs/qa/greek.md).
