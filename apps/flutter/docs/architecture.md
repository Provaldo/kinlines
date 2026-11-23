# Flutter architecture

Implements ADR-0007 (feature-first), ADR-0008 (Riverpod), ADR-0009 (drift), ADR-0010 (design system).

```
lib/
├─ main_dev.dart / main_prod.dart   # flavor entry points → bootstrap()
├─ app/                             # App widget, bootstrap, top-level providers
├─ core/
│  ├─ design_system/                # tokens (generated), theme, components (AppButton, PersonTile…)
│  ├─ router/                       # go_router config, route names
│  ├─ database/                     # drift AppDatabase, tables, migrations, encryption key
│  ├─ notifications/                # NotificationService (interface + impl)
│  ├─ platform/                     # contacts, url launching, biometrics (interfaces + impls)
│  ├─ l10n/                         # context.l10n extension + generated localizations (ARB source: /shared/i18n)
│  ├─ logging/                      # AppLogger
│  └─ utils/                        # Clock, Result, extensions
└─ features/
   ├─ people/        { domain/ data/ presentation/ }
   ├─ circles/
   ├─ facts/
   ├─ interactions/
   ├─ follow_ups/
   ├─ goals/
   ├─ reach_out/
   └─ settings/
test/   mirrors lib/ (same paths, `_test.dart`)
widgetbook/   separate Flutter app cataloguing core/design_system
```

## Layer responsibilities
| Layer | Contains | May depend on |
|---|---|---|
| `domain` | freezed entities, enums, value objects, pure rule functions (`computeContactStatus`), repository interfaces | Dart SDK, `freezed_annotation`, other features' `domain` |
| `data` | `XRepositoryImpl`, drift DAOs, row↔entity mappers | own `domain`, `core/database` |
| `presentation` | screens, widgets, Notifier controllers, route definitions | own + others' `domain`, `core/*` |

## Data flow
UI widget → `ref.watch(controllerProvider)` → controller calls repository (interface) → drift DAO → SQLite.
Reads are reactive: repositories expose `Stream`s from drift `watch()` queries, so the UI updates automatically.

## Startup
`main_<flavor>.dart` → `bootstrap(flavor)` creates the `ProviderContainer`, opens the encrypted database (fails fast if
the key or SQLCipher is broken), then runs `App` (MaterialApp.router + theme + l10n).

## Errors
Repositories throw typed `AppException`s; controllers expose `AsyncValue`; the UI renders `AsyncValue.when` with
design-system error/empty widgets.
