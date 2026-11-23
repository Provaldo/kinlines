# ADR-0002 — Flutter (Dart) for the first implementation

- **Status:** Accepted
- **Date:** 2026-11-23
- **Deciders:** Owner
- **Scope:** Product

## Context
Cross-platform mobile app (Android + iOS) built by one developer. The owner knows React/TypeScript/Expo and wants to
learn a new, marketable stack for the CV. The app needs a local DB, notifications, contacts and URL launching.

## Options considered
1. **React Native + Expo (TS)**: builds on existing skills, more job listings, iOS development from Windows via Expo. Less new learning.
2. **Flutter (Dart)**: new skill, pixel-consistent custom UI (own renderer), first-class testing (unit/widget/golden/integration), strong architecture culture. iOS needs a Mac or cloud CI.
3. **Native Kotlin + Swift**: two codebases, needs a Mac. Rejected.

## Decision
**Flutter** for v1. A React Native port may follow, so product knowledge is kept framework-agnostic (ADR-0004).

## Consequences
- Learning curve: Dart, widget composition, Riverpod.
- iOS builds go through cloud CI (ADR-0005).
- Plugins needed (drift, flutter_local_notifications, flutter_contacts, url_launcher) are mature.
