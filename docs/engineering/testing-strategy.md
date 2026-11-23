# Testing strategy

Testing pyramid: many fast tests at the bottom, few slow ones at the top.

| Level | What | Where | Speed | Runs |
|---|---|---|---|---|
| **Unit** | Business rules (BR-*), entities, mappers, controllers with fake repos | `apps/flutter/test/**/domain`, `…/data` | ms | every commit / CI |
| **Repository / DB** | drift queries & migrations against an in-memory DB | `test/**/data` | ms–s | CI |
| **Widget** | Screens & components: render, interact, assert; providers overridden | `test/**/presentation` | ms | CI |
| **Golden** | Pixel snapshots of design-system components, light/dark, text scale | `test/core/design_system` | s | CI |
| **E2E** | Real app on emulator/device, user journeys from specs | `e2e/maestro/*.yaml` | min | nightly / pre-release |
| **Manual QA** | Checklists, exploratory testing, iOS on a real iPhone via TestFlight | `docs/qa/` | — | per feature / release |

## Rules
- Every acceptance criterion maps to at least one automated test. Name tests after the AC or rule ID:
  `test('BR-GOAL-03 person with no interactions is due', …)`.
- Business-rule tests use an injected `Clock` (never `DateTime.now()` directly), so time-based rules are deterministic.
- Prefer **fakes** (in-memory repository implementations) over mocks for repositories. Mock only platform services.
- Widget tests find elements by semantic key/label, the same identifiers Maestro uses (`design/components.md`).
- Golden tests only for design-system components, not whole screens (screens change often and goldens get brittle).
- Bugs: write a failing test that reproduces the bug before fixing it.

## Coverage
Gate: 70% on `domain/` + `data/` at M1, raised to 85% by M8. UI coverage is tracked but not gated.

## Manual testing
- Per feature: `docs/qa/F-xxx.md` checklist (happy path, edge cases, a11y, dark mode, offline, permissions denied).
- Per release: `docs/qa/release-smoke.md` on Android physical device + iPhone (TestFlight).
