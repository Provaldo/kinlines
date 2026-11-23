# ADR-0004 — Monorepo with framework-agnostic docs and shared assets

- **Status:** Accepted
- **Date:** 2026-11-23
- **Deciders:** Owner
- **Scope:** Process

## Context
The owner may re-implement the app in React Native later. Specs, domain rules, design tokens and test scenarios
should not need rewriting.

## Decision
One repository:
- `docs/`: product, domain, design, process, ADRs. **No framework-specific content.**
- `shared/`: design tokens (JSON → generated per platform), canonical DB schema, source strings.
- `e2e/maestro/`: Maestro flows (black-box, they work against any implementation that uses the same accessibility identifiers).
- `apps/flutter/` (later `apps/react-native/`): implementations, each with its own `CLAUDE.md` and `docs/`.

## Consequences
- A port reuses specs, rules (rule IDs → same unit test names), tokens, schema and E2E flows.
- Implementations must use the same semantic identifiers for E2E (listed in `design/components.md`).
- CI workflows are path-filtered per app.
