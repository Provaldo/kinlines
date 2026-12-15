# F-024 — Swipe between tabs

- **Status:** Done (owner phone check on the A55, 2026-12-15)
- **Milestone:** M10 (phone polish, [device-polish.md](../../qa/device-polish.md) row 15)
- **Personas:** P1, P2
- **Related:** ADR-0027, ADR-0013 (bottom navigation), F-017 (usage counts), F-014 (tour), F-021 (calendar)

## Problem / user story
As someone using Kinlines with one hand, I want to swipe left or right to move to the next tab, not only tap the
bottom bar, so that moving between Reach out, People, Upcoming and Settings feels quick and natural.

Note: Material Design advises against swiping between bottom-bar tabs. The owner asked for it (2026-12-03), as in
many popular apps; the bar stays the main way, and swiping is an extra.

## Scope
**In:** a sideways swipe on a tab's main page moves to the tab next to it; the page follows the finger.
**Out:** swiping on opened pages (a profile, a Settings page, Plan your week, pickers); wrap-around from the last
tab to the first; a setting to turn swiping off (can come later if the friends test asks for it).

## UX
- **Where:** only on the four tab main pages (Reach out, People, Upcoming, Settings). When an opened page is on top in
  the current tab (e.g. a person's profile), a sideways swipe does nothing (owner choice 2026-12-15: no clash with
  swipe-back, and nothing gets left open by accident).
- **Order:** the bottom bar's order. Swipe left → the tab on the right; swipe right → the tab on the left. No
  wrap-around: at Reach out (first) and Settings (last) the page only stretches at the edge (Android's usual
  overscroll).
- **Feel:** the page follows the finger and the next tab slides in beside it. Let go past halfway, or with a quick
  flick, and the switch completes; otherwise it snaps back. The bottom bar's selection (and the switch itself)
  changes as soon as the finger lifts and the swipe is decided, while the page still slides; a new swipe can start
  right away, also by catching the sliding page, so swipes chain (owner, phone check 2026-12-15).
- **Same as tapping the tab:** the tab shows where you left it (scroll position, search, filters, calendar or list
  view); a snackbar from the tab you left is removed; the keyboard closes.
- **Tapping the bar is unchanged:** it switches at once, without sliding through the tabs in between. Tapping the
  current tab still returns it to its main page.
- **Inner swipes win:** where a part of the page already uses sideways swipes, it keeps them, and swiping anywhere
  else on the page switches tabs:
  - Upcoming calendar month grid: swipe for the previous / next month (F-021).
  - People filter chips row, quick-action buttons row: they scroll sideways.
- **Over the page:** sheets, dialogs, menus and the onboarding tour sit above the tabs; swiping on them never switches
  tabs.
- **Accessibility:** TalkBack / VoiceOver users keep using the bar (screen readers use their own swipe gestures).
  Once a switch completes, only the shown tab is in the accessibility tree. Text size has no effect on swiping.
- **All tabs load at start** (so the next tab is already there when it slides in, not a blank page). ADR-0027.

## Data
None.

## Business rules
None (navigation only; no domain logic).

## Acceptance criteria
- [ ] AC1 — Given Reach out's main page, when I swipe left past halfway, then People shows and the bar selects People.
  The bar selects People as soon as the finger lifts; swiping again while the page still slides carries on to
  Upcoming.
- [ ] AC2 — Given People's main page, when I swipe right, then Reach out shows.
- [ ] AC3 — Given a tab's main page, when I drag a little sideways and let go slowly, then it snaps back and the tab
  stays.
- [ ] AC4 — Given Reach out, when I swipe right, then nothing changes; given Settings, when I swipe left, then nothing
  changes.
- [ ] AC5 — Given a person's profile open in People, when I swipe sideways, then the profile stays and the tab stays.
- [ ] AC6 — Given Upcoming's calendar view, when I swipe on the month grid, then the month changes and the tab stays;
  when I swipe on the day's list below it, then the tab switches.
- [ ] AC7 — Given People, when I swipe on the filter chips row, then the chips scroll and the tab stays.
- [ ] AC8 — Given People scrolled down with a search typed, when I swipe to Upcoming and back, then the scroll position
  and the search are kept.
- [ ] AC9 — Given a snackbar on Reach out, when I swipe to People, then the snackbar is gone.
- [ ] AC10 — Given the keyboard open on People's search, when I swipe to another tab, then the keyboard closes.
- [ ] AC11 — Given any tab, when I tap another tab in the bar, then it shows at once (no slide through the tabs in
  between); tapping the current tab returns it to its main page.
- [ ] AC12 — Given a switch by swipe has completed, then only the shown tab is in the accessibility tree.
- [ ] AC13 — A switch by swipe counts as opening that tab (F-017), and starts that tab's tour part on a fresh install
  (F-014), exactly like a tap. It also counts once as the feature `tab.swipe` (BR-USAGE-01's fixed list), shown on
  Your usage as "Swipe between tabs"; a tap does not count it.
- [ ] AC14 — Given the app opened on a tab from outside (a notification, a received card), then that tab shows, and
  swiping works from there.

## Test plan
- Widget: `test/app/home_shell_swipe_test.dart` (AC1–AC14 with `tester.fling` / `tester.drag`); a11y sweep still clean.
- E2E (Maestro flow): `e2e/maestro/tab_swipe.yaml` (swipe through the four tabs and back).
- Manual QA: emulator + the owner's A55, gesture navigation and 3-button navigation (the system back swipe from the
  screen edge must still go back, not switch tabs); Greek; startup time with all tabs loading (ADR-0027).

## Decisions
- Swipes are counted separately in F-017 as the feature `tab.swipe`, to learn whether friends use it (owner
  2026-12-15). The usage server takes any well-formed key, so it needs no change.
