# ADR-0011 — Testing tools

- **Status:** Accepted
- **Date:** 2026-11-23
- **Deciders:** Owner
- **Scope:** Product + Flutter

## Decision
- Unit + widget tests: `flutter_test`, with `mocktail` where mocks are needed (prefer hand-written fakes for repositories).
- Golden tests: `alchemist` (CI-stable goldens, light/dark variants).
- E2E: **Maestro**. YAML, black-box, works for a future React Native app too, and handles system permission dialogs.
- Flutter `integration_test` only where Maestro can't reach (e.g. performance profiling).
- Coverage: `lcov`. The CI gate starts at 70% for `domain/` + `data/`.

See `docs/engineering/testing-strategy.md` for the approach.
