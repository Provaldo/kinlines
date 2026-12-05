# ISSUE-015 — TalkBack read icon buttons in the phone's language, not the app's

- **Date:** 2026-12-05
- **Area:** ui / a11y / android
- **Status:** Resolved

## Symptom
Owner's TalkBack pass on the Samsung A55 (phone in Greek, app set to English): the tabs were read by the English
voice, but the Upcoming "+" ("Add a reconnect") was read by the Greek voice, letter by letter. The same happened to
every icon-only button (⋮ menus, month arrows, the star, close buttons). With the phone and the app in the same
language it isn't heard.

## Root cause
Flutter's Android accessibility bridge tags labels, values and hints with the app's locale (`setApplicationLocale` →
a `LocaleSpan`), so TalkBack picks the matching voice. Tooltips are passed as plain text
(`AccessibilityNodeInfo.setTooltipText`, no locale), so TalkBack uses the phone's language. Icon-only buttons
(`IconButton`, `FloatingActionButton`, `PopupMenuButton`) were named only by their tooltip.

## Fix
- The app theme makes tooltips visual only: `TooltipThemeData(excludeFromSemantics: true)`.
- Every icon-only button gets its spoken name as a label: `Icon(..., semanticLabel: <same text as the tooltip>)`.
  Menus that show text use `Semantics(label: ..., excludeSemantics: true)` around it. The back and close buttons get
  labels through `ActionIconThemeData` (`backButtonIconBuilder`, `closeButtonIconBuilder`).
- Flutter's own date / time pickers name their buttons only by tooltip, so they keep tooltips spoken:
  `builder: keepTooltipSemantics` on every `showDatePicker` / `showTimePicker`. Those few buttons are still read in
  the phone's language.
- The "+" on Upcoming now says what it does: "Add a reconnect or date".

## Prevention
- `expectMeetsA11yGuidelines` runs `noSpokenTooltipsGuideline` (no semantics node may carry a tooltip), and the
  existing `labeledTapTargetGuideline` fails any button left without a label. Every feature test and the a11y sweep
  (all pages × en / el × light / dark) run both.
- `tester.pageBack()` finds the back button by its semantics tooltip, so tests use the `pageBack(tester)` helper
  (`test/helpers/settle.dart`).
- Rule in `apps/flutter/docs/conventions.md`: icon-only buttons get an icon `semanticLabel`; the tooltip is optional.
