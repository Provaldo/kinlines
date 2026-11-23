# ADR-0012 — Lints and static analysis

- **Status:** Proposed
- **Date:** 2026-11-23
- **Deciders:** Owner
- **Scope:** Flutter

## Context
Most code is written with AI help, so the rules have to be machine-enforced, not just written down. The skeleton
already uses `very_good_analysis`. This ADR records that choice and closes the gaps: Riverpod-specific mistakes and
project rules (no hard-coded colors/strings, no `DateTime.now()`).

## Options considered
1. **`flutter_lints`** (Flutter default): small rule set, misses a lot (no strict casts, few style rules).
2. **`very_good_analysis`**: strict, widely used, enables `strict-casts/inference/raw-types`. Some rules are noisy for an
   app (`public_member_api_docs`).
3. **Hand-picked rule list**: full control, but we would have to maintain it.

Extra: **`riverpod_lint`** (now a native analyzer plugin, no `custom_lint` runner) catches missing `ref.watch`
dependencies, `ref.read` in build and wrong provider shapes.

## Decision
- `very_good_analysis` with `public_member_api_docs` off. Other rules may be switched off only with a comment saying why.
- Add `riverpod_lint` as an analyzer plugin.
- **Zero-warnings policy:** CI fails on any analyzer issue, including infos (`flutter analyze` already does).
- `dart format` is enforced in CI. Line length is the Dart default (80).
- Project rules that no lint can express (`Color(0x…)` outside tokens, `DateTime.now()` outside the clock, `print(`,
  string literals in `Text(...)`) are grep checks. They run in `/check` and in a CI step, so CI enforces them too.

## Consequences
- Positive: consistent code whoever writes it; mistakes are caught in review before a human reads the diff.
- Negative: stricter lints mean more fixing on Flutter/lint upgrades (run `dart fix --apply`).
- Follow-ups: add `riverpod_lint` to tech-stack and `analysis_options.yaml`; add the grep step to CI.
