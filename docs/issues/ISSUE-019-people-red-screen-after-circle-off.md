# ISSUE-019 — People tab red screen after turning its selected circle off

- **Date:** 2026-12-06
- **Area:** ui / flutter
- **Status:** Resolved

## Symptom
Owner, A55: Professional and Flirts turned off in Settings → Circles, then the People tab showed a red screen
"Bad state: No element". Closing and reopening the app cleared it.

## Root cause
The People tab stays alive in the background (one shell branch per tab) and keeps its selected filter. The selected
filter was a circle that was now off; its chip was gone and the empty state looked the circle's name up with
`firstWhere`, which throws when nothing matches.

## Fix
`PeopleScreen` falls back to All when the selected circle is no longer in the list (off or deleted), and the empty
state no longer assumes the circle exists.

## Prevention
Widget test "BR-CIRCLE-08 the circle selected on People is turned off" (fails with the exact error without the fix).
BR-CIRCLE-08 says what happens to the filter. Avoid `firstWhere` on lists that change under a kept-alive screen; use
`.where(...).firstOrNull`.
