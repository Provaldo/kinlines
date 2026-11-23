# ISSUE-005 — widgetbook_generator sends telemetry at build time

- **Date:** 2026-11-23
- **Area:** tooling / privacy
- **Status:** Resolved (package not used)

## Symptom
Found by reading the source before adding it (`widgetbook_generator` 3.24, `lib/src/telemetry/telemetry_reporter.dart`).
On every `build_runner` run outside CI it POSTs a usage report to `https://api-eu.mixpanel.com/track` containing a
tracking id derived from the local git config, the `remote.origin.url` (our repo is private), the package name and the
use-case names.

## Root cause
Opt-out telemetry built into the generator (skipped only when a CI environment variable is set).

## Fix
Not using `widgetbook_generator` / `widgetbook_annotation`. Widgetbook use cases are registered by hand in
`apps/flutter/widgetbook/lib/main.dart`, which is simple for a small catalog and needs no codegen step.
(Alternative if the catalog grows a lot: disable the `widgetbook_generator:telemetry` builder in `build.yaml` and verify.)

## Prevention
CLAUDE.md rule 9 (no network calls without an ADR) also applies to dev tooling. Skim a new dev dependency's source for
`HttpClient` / `http` / analytics before adding it. Recorded as "rejected" in `apps/flutter/docs/tech-stack.md`.
