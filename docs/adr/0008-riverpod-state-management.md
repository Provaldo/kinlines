# ADR-0008 — Riverpod for state management and dependency injection

- **Status:** Accepted
- **Date:** 2026-11-23
- **Deciders:** Owner
- **Scope:** Flutter

## Options considered
1. **Riverpod (with code generation)**: compile-safe DI + state, easy overrides in tests, async support, widely used.
2. **Bloc/Cubit**: very explicit and popular in enterprise, but more boilerplate.
3. **Provider / setState**: too limited at this scale.

## Decision
Riverpod with `riverpod_generator` (`@riverpod` annotations). Repositories are exposed as providers, and UI state
lives in `Notifier`/`AsyncNotifier`. Tests override providers with fakes.

## Consequences
There is one way to do DI and state. Bloc is not used.
