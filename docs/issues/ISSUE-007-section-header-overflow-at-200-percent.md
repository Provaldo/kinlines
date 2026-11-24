# ISSUE-007 — Section headers overflow at 200% text on a phone

- **Date:** 2026-11-24
- **Area:** ui / a11y
- **Status:** Resolved

## Symptom
On a person page at phone width (412 dp) with 200% text, the Interactions, Important dates and Facts headers
overflowed by 48–244 px (yellow/black stripes): the title and its action button ("Add date"…) didn't fit on one
line. Found by the F-010 200% test; already present on `main`.

## Root cause
`SectionHeader` laid out title and action in a `Row` with an `Expanded` title, so a wide action button had nowhere
to go. The earlier 200% tests ran at the default 800×600 test size, where it fits.

## Fix
`SectionHeader` uses a `Wrap` (space-between, centered): the action stays on the right when it fits and moves
under the title when it doesn't (F-010 PR).

## Prevention
200% text tests call `usePhoneViewport(tester)` first, like the a11y tests (testing-howto.md).
