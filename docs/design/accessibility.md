# Accessibility

Target: **WCAG 2.2 AA** on both platforms.

- Contrast ≥ 4.5:1 for text, ≥ 3:1 for large text and UI elements. Tokens are validated in light and dark.
- Touch targets ≥ 48×48 dp.
- Every interactive element has a semantic label; images are decorative or labeled.
- Status is never shown by color alone (StatusBadge = color + icon + text).
- Supports system text scaling up to 200% without clipping. Golden tests include 1.0 and 2.0 scale.
- Logical focus/reading order; screen readers tested with TalkBack (Android) and VoiceOver (iOS, via TestFlight).
- Respects "reduce motion".

Enforcement: [ADR-0013](../adr/0013-accessibility.md) (token contrast tests, guideline matchers in widget tests, 2× text goldens).
