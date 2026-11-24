# ADR-0013 — Accessibility standard and how it is enforced

- **Status:** Accepted
- **Date:** 2026-11-23
- **Deciders:** Owner
- **Scope:** Product (agnostic) + Flutter

## Context
`docs/design/accessibility.md` sets the target (WCAG 2.2 AA), but nothing enforces it yet. Accessibility added at the
end (M9) is expensive. Built in from the first component, it costs very little.

## Options considered
1. **Manual a11y pass before release only:** cheap now, expensive rework later, easy to regress.
2. **WCAG 2.2 AA enforced continuously:** automated checks on every component and screen, plus manual screen-reader
   QA each milestone.
3. **AAA:** stricter contrast (7:1) etc. It limits the visual direction a lot, and the store doesn't require it.

## Decision
Option 2, WCAG 2.2 AA, using only tools we already have (no new packages):
- **Tokens:** every text/background token pair is contrast-checked (≥ 4.5:1 text, ≥ 3:1 large text/UI) in light and dark
  by a unit test on the generated tokens.
- **Widget tests:** every design-system component and every screen test runs Flutter's guideline matchers:
  `androidTapTargetGuideline`, `iOSTapTargetGuideline`, `labeledTapTargetGuideline`, `textContrastGuideline`.
- **Text scaling:** goldens at 1.0× and 2.0×. No clipping or overflow allowed at 2.0×.
- **Semantics:** every interactive widget has a label and a test id (`docs/design/components.md`). Status is never shown
  by color alone. Respect reduce-motion (`MediaQuery.disableAnimations`) and bold-text settings.
- **Manual:** TalkBack on Android every feature (QA checklist), VoiceOver on iOS via TestFlight each milestone.

## Consequences
- Positive: Maestro E2E tests use the same semantics ids, so a11y and testability reinforce each other. Accessibility is also good CV material.
- Negative: somewhat more test code per component.
- Follow-ups: a `expectMeetsA11yGuidelines(tester)` helper in `test/helpers/`; add a11y rows to the QA template; link
  this ADR from `accessibility.md`.
