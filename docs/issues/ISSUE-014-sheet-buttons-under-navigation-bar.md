# ISSUE-014 - Save in bottom sheets sat under the navigation buttons

- **Date:** 2026-12-01
- **Area:** flutter / ui / android
- **Status:** Resolved

## Symptom
On the Samsung A55 (3-button navigation), the log sheet's Save button was partly under the system navigation bar.

## Root cause
Android 15+ draws apps edge to edge. `showModalBottomSheet(useSafeArea: true)` only keeps the top safe; the editor
sheets padded the bottom by the keyboard (`viewInsets`) only, which is 0 when the keyboard is closed. The emulator uses
gesture navigation (a thin bar), so it barely showed.

## Fix
`sheetInsets(context)` in the design system: the larger of the keyboard and the navigation bar. Used by all nine
editor sheets (incl. the goal and circle reminder sheets, found on the second phone check).

## Prevention
New sheets use `sheetInsets`. Phone checks use 3-button navigation at least once.
