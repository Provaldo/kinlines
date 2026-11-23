# CLAUDE.md — Flutter app

Read the root `CLAUDE.md` first. This file adds the Flutter-specific rules.

## Must-read before coding
- `docs/architecture.md`: where every kind of file goes.
- `docs/conventions.md`: naming, widgets, providers, errors, logging.
- `docs/tech-stack.md`: the **only** allowed packages. Adding one requires an ADR plus an entry there.
- `docs/testing-howto.md`: how to write each test type.

## Hard rules
- Layers: `presentation → domain ← data`. `domain/` never imports Flutter, drift or any plugin.
- State & DI only through Riverpod generated providers (`@riverpod`). No singletons, no `get_it`, no global mutable state.
- Never call `DateTime.now()` in domain/data code. Use the injected `clockProvider`.
- Import `package:material_ui/material_ui.dart`, never `package:flutter/material.dart` (ISSUE-004).
- UI uses `lib/core/design_system` components and `context.tokens` / theme / `AppSpacing`… No `Color(0x…)`, no literal paddings,
  no inline `TextStyle(...)`, no hard-coded user-facing strings (use `context.l10n`).
- Every interactive widget gets the test id from `docs/design/components.md` (`Key` + `Semantics(identifier:)`).
- Generated files (`*.g.dart`, `*.freezed.dart`) are never edited by hand. Run
  `dart run build_runner build --delete-conflicting-outputs`.
- DB schema change → bump drift `schemaVersion`, run `dart run drift_dev make-migrations`, write the step in
  `app_database.dart`, keep `test/drift/` green (add a data test), update `shared/db/schema.sql` and
  `docs/domain/data-model.md`.
- Log via `AppLogger` only; never log personal data.

## Commands
```
flutter pub get
flutter gen-l10n
dart run build_runner build --delete-conflicting-outputs
dart run tool/generate_tokens.dart        # after editing shared/design-tokens/tokens.json
dart format .
flutter analyze
dart run tool/check_rules.dart
flutter test --coverage
flutter run --flavor dev -t lib/main_dev.dart
```
