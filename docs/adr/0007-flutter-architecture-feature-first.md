# ADR-0007 — Feature-first layered architecture (Flutter)

- **Status:** Accepted
- **Date:** 2026-11-23
- **Deciders:** Owner
- **Scope:** Flutter

## Context
We need a structure that keeps AI-generated code consistent, testable and easy to navigate.

## Options considered
1. **Layer-first** (`lib/models`, `lib/screens`, …): simple, but features get scattered across folders.
2. **Feature-first, each feature split into domain / data / presentation** (a light Clean Architecture, common in the Riverpod community).
3. **Full Clean Architecture** with use-case classes for everything: heavy boilerplate.

## Decision
Option 2. `lib/core/` holds cross-cutting code (design system, theme, router, database, notifications, platform
services, l10n). Features live in `lib/features/<feature>/{domain,data,presentation}`.
- `domain/`: pure Dart. Entities (freezed), value objects, business-rule functions, repository **interfaces**. No Flutter imports.
- `data/`: repository implementations, drift DAOs, mappers.
- `presentation/`: screens, widgets, controllers (Riverpod Notifiers).

Use-case classes only when logic spans several repositories.
Dependency direction: presentation → domain ← data. Features never import another feature's `data/` or `presentation/` internals.

## Consequences
Every new file has an obvious place (see `apps/flutter/docs/architecture.md`).
