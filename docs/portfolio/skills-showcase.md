# Skills showcase

What this project demonstrates, and where to find the evidence. Keep this updated: it's the source for the CV,
the README and interview talking points.

| Skill | Evidence in repo | Status |
|---|---|---|
| Cross-platform mobile (Flutter/Dart) | `apps/flutter`: 18 specified features built, Android + iOS (iOS compiled on Codemagic) | ✅ |
| Clean, feature-first architecture | ADR-0007, `apps/flutter/docs/architecture.md`, `lib/features/*/{domain,data,presentation}` | ✅ |
| State management & DI (Riverpod) | ADR-0008, platform services behind interfaces overridden in tests (`lib/core/platform`) | ✅ |
| Local-first, encrypted persistence & migrations (drift/SQLCipher) | ADR-0003, ADR-0009, schema v15 with migration tests, key rotation, encrypted backups (ADR-0021) | ✅ |
| Design system, design tokens, theming (light/dark), Widgetbook | ADR-0010, `shared/` tokens → `tool/generate_tokens.dart`, `lib/core/design_system`, `apps/flutter/widgetbook` | ✅ |
| Accessibility (WCAG 2.2 AA) & i18n | ADR-0013, ADR-0014, `docs/design/accessibility.md`, a11y sweep test (pages × en/el × light/dark), full Greek translation | ✅ |
| Testing pyramid: unit, widget, golden, E2E (Maestro) | ADR-0011, `docs/engineering/testing-strategy.md`, 879 tests in CI, `e2e/maestro` | ✅ |
| CI/CD (GitHub Actions, Codemagic, store releases) | `.github/workflows/ci.yml`, `codemagic.yaml`, `release-process.md` (store releases still to do) | 🟨 |
| Native integration (contacts, notifications, intents/URL schemes, biometrics) | F-007, F-010, F-011, F-012, F-015; Kotlin/Swift method channels (ADR-0018, ADR-0019) | ✅ |
| Privacy/security engineering | `security-privacy.md`, no INTERNET permission in release enforced by `tool/check_rules.dart`, app lock (ADR-0020), no names on the lock screen (ISSUE-013) | ✅ |
| Real-device QA | `docs/qa/` per feature, `docs/qa/device-polish.md` (findings from daily use on a Samsung A55) | ✅ |
| Documentation & decision-making (ADRs, specs) | `docs/`: 22 ADRs, feature specs with acceptance criteria, `docs/issues/` | ✅ |
| AI-assisted engineering with guardrails | `CLAUDE.md`, `apps/flutter/CLAUDE.md`, `.claude/commands` | ✅ |
| Product thinking (personas, positioning, roadmap, acceptance criteria) | `docs/product` | ✅ |
| On-device AI (planned) | M11 spike: speech-to-text + a small model on the phone, measured before building | ⬜ |

## Talking points
- Why Flutter over React Native for this app (ADR-0002), and keeping product docs framework-agnostic (ADR-0004).
- Local-first with no network at all: what it costs (no sync) and how it's enforced (ADR-0019, CI rule check).
- Designing a sync-ready local-first schema; 15 schema versions with migration tests.
- Making time-based business rules testable (injected clock, rules tested by ID).
- Things only a real phone caught: lock-screen notification text, nav bar over sheets, predictive back (docs/issues).
- Running an onboarding tour on a sandbox database so it never touches user data (ADR-0022).
- Working with an AI coding assistant: specs first, ADRs, review of every PR, device checks.
