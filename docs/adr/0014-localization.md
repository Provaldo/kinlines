# ADR-0014 — Localization (i18n) and future translations

- **Status:** Proposed
- **Date:** 2026-11-23
- **Deciders:** Owner
- **Scope:** Product (agnostic) + Flutter

## Context
The app ships in English first. More languages will follow (Greek is the likely second; see "Open question"). The skeleton
already generates strings from ARB files in `/shared/i18n`. This ADR fixes the format, the rules and the translation workflow.

## Options considered
1. **Flutter `gen-l10n` + ARB** (official): type-safe getters, ICU plurals/selects, no extra package. ARB is a standard
   format that translation services (Crowdin, Weblate, Lokalise) and a React Native port (via i18next converters) can read.
2. **`slang`**: nicer JSON/YAML files and namespaces, but it's a third-party format and needs its own codegen.
3. **`easy_localization`**: runtime-loaded strings and not type-safe; it also depends on `shared_preferences`.

## Decision
Option 1.
- **Source of truth:** `shared/i18n/app_<locale>.arb`. English (`app_en.arb`) is the template. Keys are
  `feature_context_meaning`, and every key has a `@description` for translators.
- **No string concatenation:** use ICU placeholders, `{count, plural, …}` and `{gender, select, …}`.
- **Dates, numbers, relative times** are formatted with `intl` using the active locale, never by hand.
- **Layout is RTL-ready:** use `EdgeInsetsDirectional` / `AlignmentDirectional` and `start/end`, never `left/right`.
  This costs nothing now and keeps Arabic/Hebrew possible later.
- **Language choice:** follows the system language. An in-app override (Settings) comes with the second language.
- **Missing translations** fall back to English. CI fails if a non-template ARB has keys the template doesn't have, and
  `untranslated-messages-file` lists the gaps.
- **Workflow:** the owner translates Greek by hand. If more languages come, connect a translation service to the GitHub
  repo; it only touches ARB files, and the app makes no network calls for translation.
- **Store listing and privacy policy** are translated together with each new language.

## Open question for the owner
Which languages, and when? Proposal: **English at v1, Greek before the public release (M8)**.

## Consequences
- Positive: adding a language means adding one file. Translations can be reused by a React Native port.
- Negative: some discipline needed (descriptions, no concatenation). This is enforced in review and by the `/check` grep for string literals.
- Follow-ups: widget test at a long-string locale (pseudo-locale or German-length strings) to catch overflow.
