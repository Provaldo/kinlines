# ADR-0010 — Design tokens as source of truth + in-app design system

- **Status:** Accepted
- **Date:** 2026-11-23
- **Deciders:** Owner
- **Scope:** Product + Flutter

## Decision
- Visual decisions (color, typography, spacing, radius, elevation, motion) live in `shared/design-tokens/tokens.json` (W3C design-tokens format) and are framework-agnostic.
- Flutter: a generator script produces Dart token classes. The theme (Material 3 `ThemeData` + `ThemeExtension`s) uses only tokens. Light and dark from day 1.
- Reusable UI lives in `lib/core/design_system/`. Feature code composes these components and never styles raw Material widgets ad hoc.
- **Widgetbook** catalogs every design-system component with its states. Golden tests cover them in light and dark.

## Consequences
Consistent UI, theming in one place, and a showcase-quality component library. A React Native port reuses the tokens.
