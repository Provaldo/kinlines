# ADR-0022 — Onboarding tour: real pages in a sandbox with sample data

- **Status:** Accepted
- **Date:** 2026-11-25
- **Deciders:** Owner (F-014 spec: read-only tour, sample data in memory, built in-house)
- **Scope:** Product + Flutter

## Context
F-014 walks a new user through the real pages, spotlighting one element per step, with **made-up sample data** while
the user's own data is never read or written. On first launch the user's list is empty, so the pages need data to be
worth showing. The spec rules out new packages ("an overlay + a painter").

## Options considered
**Where the sample data comes from**
1. **A second Riverpod `ProviderContainer` (the sandbox)** with the database provider overridden by a fresh
   **in-memory database**, filled through the normal repositories. The same page widgets run on it unchanged; every
   provider (people, goals, reach-out lists, dates…) recomputes from the sample data. Platform providers
   (launcher, share sheet, scanner, contacts, biometrics, notifications, recent-apps privacy, keystore) are
   replaced with no-ops so nothing reaches the phone.
2. A nested `ProviderScope` overriding the database: providers that don't declare `dependencies` are not re-created
   in a child scope, so most of them would keep reading the user's database. Rejected.
3. Screenshots or hand-built mock pages: drift out of date with every UI change, and Greek / dark / 200% text would
   all need their own images. Rejected.
4. Write sample rows into the user's database and delete them afterwards: breaks "never read or written", and a
   crash mid-tour would leave fake people behind. Rejected.

**Showing the pages**
1. **A second `Router` on the sandbox's `GoRouter`, inside `MaterialApp.router`'s builder** (`TourGate`, under the
   app lock). The real app stays built but offstage, so its screens and state are untouched and come back as they
   were. The tour pages are wrapped in `AbsorbPointer`, `ExcludeFocus` and `ExcludeSemantics`: only the tip's
   Next / Skip respond. The router gets no back-button dispatcher; Android back goes to the gate (= Skip).
2. Swap the whole `MaterialApp` while touring: the real app's pages would be rebuilt from scratch afterwards.
   Rejected.

**Finding the spotlight target**: elements are found by their existing test ids (`TestId` keys, components.md), so
pages need no tour-specific code. The search skips inactive tabs (`Offstage`) and covered pages (`TickerMode` off),
scrolls the target into view and waits until its bounds stop moving (page transitions, data loading). A target that
never appears shows the tip centered, so the tour can't get stuck.

## Decision
Options 1 / 1 above. The sandbox lives for one tour: created when it starts (first launch or Settings → Take the
tour), disposed with its database when it ends. Only `tour_completed` is written to the user's database, when the
tour ends with Done or a confirmed Skip. (F-014 change 1: `tour_seen`, the parts seen; each part runs in a
sandbox of its own.)

## Consequences
- New pages appear in the tour for free; a renamed test id breaks the tour's widget test (every step asserts its
  target was found), not the user.
- The sandbox database is plain SQLite in memory (no SQLCipher key): it only ever holds the sample data.
- Each tour costs one in-memory database and a second widget tree for the tour's length; negligible.
- Widget tests can't run drift, so they replace the sandbox's data with fake repositories (`tourDataProvider`);
  a plain `test()` seeds the real in-memory database.
- The design system gains `tourScrim` (black at 60 %; the token generator now accepts `#RRGGBBAA`),
  `tourTipMaxWidth` and `tourArrow`.
