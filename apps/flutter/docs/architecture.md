# Flutter architecture

Implements ADR-0007 (feature-first), ADR-0008 (Riverpod), ADR-0009 (drift), ADR-0010 (design system).

```
lib/
├─ main_dev.dart / main_prod.dart   # flavor entry points → bootstrap()
├─ app/                             # App widget, bootstrap, top-level providers
├─ core/
│  ├─ design_system/                # design_system.dart barrel; tokens/ (GENERATED), theme/, components/
│  ├─ router/                       # go_router config, route names
│  ├─ database/                     # drift AppDatabase, tables, migrations, encryption key
│  ├─ notifications/                # NotificationService (interface + impl)
│  ├─ platform/                     # BackupFiles (channel `app.kinlines/files` + share_plus) - ADR-0021; Authenticator (local_auth), PrivacyScreen, SecretStore (secure storage) - ADR-0020; ContactsSource (flutter_contacts, ADR-0016); Launcher (url_launcher, ADR-0017); Sharer (share_plus), CardScanner (mobile_scanner), IncomingCards (channel `app.kinlines/incoming`) - ADR-0019; device region (MethodChannel `app.kinlines/device`, ADR-0018)
│  ├─ l10n/                         # context.l10n extension + generated localizations (ARB source: /shared/i18n)
│  ├─ logging/                      # AppLogger
│  └─ utils/                        # Clock, Result, extensions
└─ features/
   ├─ people/        { domain/ data/ presentation/ }
   ├─ circles/
   ├─ dates/                         # F-004 important dates + Upcoming tab
   ├─ facts/                         # F-003 facts
   ├─ important_people/              # F-003 person links
   ├─ interactions/                  # F-005 log, timeline, last contacted
   ├─ follow_ups/                    # F-006
   ├─ contact_methods/               # F-010 numbers, emails, app handles; BR-CONTACT-04 normalization
   ├─ contacts_import/               # F-010 import / update from phone contacts (uses core/platform ContactsSource)
   ├─ contact_exchange/              # F-015 my cards, vCard codec, QR / share sheet, share a person
   ├─ quick_actions/                 # F-011 links per app (QuickActionLinks), BR-QA rules, bar / sheet / "Log this?"
   ├─ upcoming/                      # Upcoming tab: dates + follow-ups (F-004, F-006)
   ├─ goals/
   ├─ reach_out/                     # (M5)
   ├─ backup/                        # F-013 BackupEngine (SQLCipher ATTACH: export, merge, replace), BackupService, Backup & data / restore / typed-confirm screens
   ├─ crashes/                       # F-025 crash reports (ADR-0028): frame cleaning, grouping, limits, report JSON in domain/; CrashLog (JSON file in the support folder, sync IO) + CrashRecorder (hooked up in bootstrap) in data/; Problem reports screen
   ├─ export/                        # F-023 export: pure encoders (iCalendar, CSV) + selection rules in domain/; ExportReader (rows, reusing the repositories' static `toDomain` mappers) + ExportService (files in the backup work folder) in data/; Export screen
   ├─ app_lock/                      # F-012 lock settings, PIN hash, AppLock controller, AppLockGate (in MaterialApp.router's builder), lock / set-PIN / Security screens
   ├─ usage/                        # F-017 on-device usage counts (ADR-0023): UsageKey list, repository, UsageListener, Your usage
   ├─ tour/                          # F-014 onboarding tour: TourGate (sandbox ProviderContainer + second Router, ADR-0022), sample data, spotlight overlay, steps
   └─ settings/                      # Settings tab (M1: entry to Circles)
test/   mirrors lib/ (same paths, `_test.dart`)
tool/         generate_tokens.dart (tokens.json → app_tokens.dart), check_rules.dart (ADR-0012)
widgetbook/   separate Flutter app cataloguing core/design_system (dev tool, never shipped)
assets/fonts/ bundled Manrope + OFL license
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
`main_<flavor>.dart` → `bootstrap(flavor)` opens the encrypted database with `openAppDatabase()` (fails fast if
the key or SQLCipher is broken), overrides `appDatabaseProvider` with it, then runs `App` (MaterialApp.router +
theme + l10n). `AppLockGate` (F-012) wraps the router in `MaterialApp.router`'s builder: before the first unlock
the app isn't built; later locks keep it offstage. A custom back-button dispatcher stops Android back from popping
pages hidden under the lock. `TourGate` (F-014, ADR-0022) sits inside it: while the onboarding tour runs, the real
app is offstage and a second `Router` shows the same pages from a sandbox `ProviderContainer` (in-memory database
with sample data, no-op platform services). Navigation: `StatefulShellRoute` with one branch per bottom tab (`app/home_shell.dart`); the branches sit in a
`PageView` (`app/swipe_tabs.dart`, F-024 / ADR-0027), all preloaded, swipeable on the tabs' main pages only.

## Errors
Repositories throw typed `AppException`s; controllers expose `AsyncValue`; the UI renders `AsyncValue.when` with
design-system error/empty widgets.

## Design system (ADR-0010)
`shared/design-tokens/tokens.json` → `dart run tool/generate_tokens.dart` → `lib/core/design_system/tokens/app_tokens.dart`
(committed; CI fails if stale) → `AppTheme.light(theme)/dark(theme)` for an `AppColorTheme` (Material 3 `ThemeData` +
`AppThemeTokens.of(theme, brightness)` extension, ADR-0029; the theme and `ThemeMode` come from
`appearance_controller.dart`, read at start-up in `bootstrap()`) →
components in `components/` → features. Feature code imports `core/design_system/design_system.dart` only.

## Cross-feature use
A feature's presentation layer may watch another feature's **controller providers** (e.g. `personProvider`,
`followUpsControllerProvider`), never its widgets or data classes. Screens that combine features (the Upcoming tab)
live in their own feature (`features/upcoming/`).

## material_ui vs flutter/material
Flutter 3.47 moved Material out of the SDK into `material_ui`. Its `ThemeData`, `MaterialApp` and
`MaterialLocalizations` are **different types** from the deprecated `package:flutter/material.dart` ones. So:
- always import `material_ui`;
- use `appLocalizationsDelegates` (core/l10n), never `AppLocalizations.localizationsDelegates`;
- a dependency that still uses flutter/material (e.g. Widgetbook) needs its own app/theme builder, or
  `MaterialUiCompatibilityBridge`. See ISSUE-004.
