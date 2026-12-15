# ISSUE-023 — "Reveal this widget" scrolled the tab pager and switched tabs

- **Date:** 2026-12-15
- **Area:** ui / flutter
- **Status:** Resolved

## Symptom
After the tabs moved into a `PageView` (F-024, ADR-0027), 95 existing widget tests failed: a widget found a moment
earlier was gone after `tester.ensureVisible(...)`, e.g. Upcoming's `btn-upcoming-view` ("Bad state: No element").

## Root cause
`Scrollable.ensureVisible` (and a render object's `showOnScreen`, used by a text field's caret and a screen reader's
focus) scrolls **every** scrollable above the widget, not only the nearest one. The pager is one of them: with
alignment 0 it scrolled so the widget sat at its left edge, i.e. part-way to another tab, settled, and the shell
switched tabs. On a phone the same could happen when a field gets focus or TalkBack moves focus.

## Fix
`SwipeTabs` only lets the pager move for a drag (a `ScrollStartNotification` with `dragDetails`); any other scroll of
the pager is undone in a microtask, before the frame is drawn. Taps and links jump it with a guard flag.

## Prevention
Regression test in `test/app/home_shell_swipe_test.dart` ("revealing a widget … never moves the pager"); the whole
suite uses `ensureVisible` widely, so a regression shows up at once. Note in ADR-0027's consequences.
