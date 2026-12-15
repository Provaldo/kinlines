# ADR-0027 — Tabs in a swipeable pager

- **Status:** Accepted (owner 2026-12-15)
- **Date:** 2026-12-15
- **Deciders:** Owner
- **Scope:** Product + Flutter

## Context
F-024 lets the user swipe between the four tabs, with the page following the finger (owner choice 2026-12-15), only
on the tabs' main pages. The tabs are a go_router `StatefulShellRoute.indexedStack`: each tab has its own navigator,
kept alive, and only the current one is shown. Nothing slides.

## Options considered
1. **A custom `navigatorContainerBuilder` with a `PageView`**: go_router hands the container the branch navigators,
   already wrapped to stay alive in a pager. Swiping is turned off while an opened page is on top in the current tab
   (`router.state.matchedLocation` is not a tab's main path, as the tour gate already checks). A completed swipe calls
   `shell.goBranch`, the same as a tap; taps and outside navigation jump the pager without sliding. Branches get
   `preload: true`, so the tab sliding in is already built. No new package.
2. **A flick detector over the existing `IndexedStack`** plus a short slide animation: least code, but the page
   does not follow the finger (the owner's choice).
3. **`TabBarView` with a `TabController`**: a `PageView` underneath with extra tab-bar plumbing we don't use, and its
   own index that must be kept in step with go_router's.

## Decision
**Option 1.** The container lives in `lib/app/` next to `HomeShell`, and the router uses
`StatefulShellRoute(navigatorContainerBuilder: …)` instead of `.indexedStack`.

## Consequences
- Positive: native feel; tab state, back handling and deep links keep going through go_router; `goBranch` stays the
  one way to switch tabs, so usage counts (F-017) and tour parts (F-014) need no change.
- Negative / trade-offs: all four tabs build at startup (People's list, Upcoming's dates) instead of on first visit;
  measure startup on the A55 and drop `preload` for a tab if it costs noticeably. While a swipe is in progress both
  tabs are on screen, so the container must turn off tickers and semantics for the tabs not shown once it settles.
- Found while building (ISSUE-023): the pager is a scrollable, so "reveal this widget" (`ensureVisible`, a caret,
  a screen reader's focus) scrolls it too. Only a drag may move it; any other scroll is undone before the frame.
- Follow-ups: check that preloading does not count tab opens (F-017) or start tour parts (F-014) for tabs the user
  has not visited.
