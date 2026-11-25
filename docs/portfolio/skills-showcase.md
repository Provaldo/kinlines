# Skills showcase

What this project demonstrates, and where to find the evidence. Keep this updated: it's the source for the CV,
the README and interview talking points.

| Skill | Evidence in repo | Status |
|---|---|---|
| Cross-platform mobile (Flutter/Dart) | `apps/flutter` | ⬜ |
| Clean, feature-first architecture | ADR-0007, `apps/flutter/docs/architecture.md` | 🟨 |
| State management & DI (Riverpod) | ADR-0008 | ⬜ |
| Local-first, encrypted persistence & migrations (drift/SQLCipher) | ADR-0003, ADR-0009 | ⬜ |
| Design system, design tokens, theming (light/dark), Widgetbook | ADR-0010, `lib/core/design_system` | ⬜ |
| Accessibility (WCAG 2.2 AA) & i18n | `docs/design/accessibility.md` | ⬜ |
| Testing pyramid: unit, widget, golden, E2E (Maestro) | ADR-0011, `docs/engineering/testing-strategy.md` | ⬜ |
| CI/CD (GitHub Actions, Codemagic, store releases) | `.github/workflows`, `codemagic.yaml`, `release-process.md` | 🟨 |
| Native integration (contacts, notifications, intents/URL schemes, biometrics) | F-007, F-010, F-011, F-012 | ⬜ |
| Privacy/security engineering | `security-privacy.md` | 🟨 |
| Documentation & decision-making (ADRs, specs) | `docs/` | ✅ |
| AI-assisted engineering with guardrails | `CLAUDE.md`, `.claude/commands` | ✅ |
| Product thinking (personas, roadmap, acceptance criteria) | `docs/product` | ✅ |

## Talking points (fill as we go)
- Why Flutter over React Native for this app (ADR-0002).
- Designing a sync-ready local-first schema.
- Making time-based business rules testable (injected clock).
