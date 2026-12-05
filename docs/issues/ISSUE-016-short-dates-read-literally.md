# ISSUE-016 — TalkBack read short dates literally ("Sun 6")

- **Date:** 2026-12-05
- **Area:** ui / a11y
- **Status:** Resolved

## Symptom
Owner's TalkBack pass: the Plan your week day chips ("Sun 6", "Κυρ 6") were read as written: "sun six". Same for the
other short dates ("Fri, Mar 14") on reconnects, Upcoming rows and the reschedule sheet.

## Root cause
The screen reader reads the visible text. Abbreviated weekday and month names (`DateFormat.E`, `MMMEd`) aren't
expanded by the speech engine.

## Fix
Short dates stay short on screen and get a spoken label in full (`DateFormat.MMMMEEEEd`: "Sunday, December 6",
"Κυριακή, 6 Δεκεμβρίου"):
- `SpokenText` (design system): visible text + spoken label.
- `AppFilterChip.semanticLabel`, `PersonRowHeader.subtitleSpoken`.
- `followUpDayText` / `followUpWhenText` / `dayText` take `spoken: true` for the full form.
- Used on: Plan your week day chips, "Week of …", suggestion reasons and carried-over rows; Upcoming rows; the
  profile's reconnects; the reconnect sheet's day chip; the reschedule options.

## Prevention
Tests check that "Tue 9" / "Mon, Mar 15" are shown but read in full (weekly plan, Upcoming). Rule in
`apps/flutter/docs/conventions.md`: an abbreviated date on screen gets a spoken label in full.
