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
The token contrast test runs every colour theme (F-026, ADR-0029) in light and dark, so a new theme can't ship below these ratios.

## Automated sweep (M9)
`apps/flutter/test/a11y/a11y_sweep_test.dart` opens every main page with sample data, in English and Greek, light and
dark, and runs the four guideline checks of ADR-0013 on each. A new top-level page goes into its list. Screen-reader
QA stays manual (TalkBack per feature, VoiceOver via TestFlight).

## Screen readers: names and dates (ISSUE-015, ISSUE-016)
- **Icon-only buttons are named by a label, not a tooltip.** Android reads tooltips in the phone's language whatever
  the app's language is, so the theme makes tooltips visual only and each icon gets a `semanticLabel`. Every
  guideline check also fails a node that still carries a spoken tooltip. Flutter's date / time pickers are the
  exception (their buttons have nothing else).
- **Short dates are read in full.** "Sun 6" or "Fri, Mar 14" stay short on screen and get a spoken label
  "Sunday, December 6" (`SpokenText`, `AppFilterChip.semanticLabel`).
- TalkBack needs a voice for the phone's language: on a Samsung, Settings → General management → Text-to-speech →
  Google's engine with the Greek voice data, or Greek is spelled letter by letter.
