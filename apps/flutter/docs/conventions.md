# Flutter conventions

## Naming
- Files `snake_case.dart`; classes `PascalCase`; providers end with `Provider` (generated).
- Screens `XScreen`, reusable widgets by purpose (`PersonTile`), controllers `XController`.
- Repository interface `PeopleRepository`, implementation `DriftPeopleRepository`, test fake `FakePeopleRepository`.

## Widgets
- Prefer `StatelessWidget`/`ConsumerWidget`; small widgets as classes, not helper methods returning widgets.
- `const` constructors wherever possible.
- One public widget per file (private helpers allowed).
- Screens do layout + wiring only; logic lives in controllers or domain.

## Riverpod
- `@riverpod` codegen only. `keepAlive: true` only for app-wide services (database, repositories).
- `ref.watch` in build, `ref.read` in callbacks. Never `ref.read` inside build.

## Models
- Entities: `@freezed` immutable classes in `domain/`. Use enums for closed sets (Medium, FactType).
- IDs: `String` UUID v4 (`uuid` package) generated in the domain/repository layer.

## Strings & l10n
- All user-facing text in `core/l10n/app_en.arb` (Greek `app_el.arb` later). Keys are `feature_context_meaning`.

## Lints
`very_good_analysis` + a few project rules in `analysis_options.yaml`. Zero warnings policy.

_Add new conventions here when a pattern repeats twice. Don't let the third occurrence invent its own style._
