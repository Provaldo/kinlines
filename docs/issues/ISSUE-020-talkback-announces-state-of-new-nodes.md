# ISSUE-020 — TalkBack announces "collapsed" for a row that just appeared

- **Date:** 2026-12-07
- **Area:** ui / a11y / flutter (Android 16+)
- **Status:** Open (Flutter bug; no app workaround)

## Symptom
On a person page, opening "Given (n)" made TalkBack say "Πλήρως αναπτυγμένη. Συμπτύχθηκε." ("Fully expanded.
Collapsed."). Moving focus away and back to the button: only "Fully expanded". Before F-022 AC6 gave the button an
expanded state, it said only "Συμπτύχθηκε". Samsung A55, Android 17, Flutter 3.50.1.

## Root cause
Flutter's Android accessibility bridge (`AccessibilityBridge.java`, `SemanticsObject.updateWith`) sets
`hadPreviousConfig = true` before it stores the node's first flags, so a node that just appeared compares its flags
with 0 and looks changed. On API 36+ the bridge then sends `CONTENT_CHANGE_TYPE_EXPANDED` / `_CHECKED` for it. The
given row that appears has a ⋮ `PopupMenuButton` (Flutter gives it `expanded: false`) and a checked checkbox, so
TalkBack speaks the ⋮'s "collapsed" right after the button's "fully expanded".

Checked on the Pixel 8 emulator with `adb shell uiautomator events`: opening the list sends two
`CONTENT_CHANGE_TYPE_EXPANDED` events and one `CONTENT_CHANGE_TYPE_CHECKED`; closing it sends one
`CONTENT_CHANGE_TYPE_EXPANDED` (the button only).

## Fix
None in the app: the button's own state is right (F-022 AC6), and hiding the ⋮'s state would be wrong everywhere
else. Any list that shows new rows with a ⋮ or checkbox can do the same. To do: report it to Flutter and re-check
after a Flutter upgrade.

## Prevention
When TalkBack says an odd state right after something appears, record the events with
`adb shell uiautomator events` before changing semantics: the extra event may belong to a new node, not the one
tapped.
