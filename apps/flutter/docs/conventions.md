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
- Don't `await ref.read(x.future)` in Notifier methods when `x` depends on other async providers: unlistened providers
  are paused and the future may never complete (ISSUE-008). Read the repository / a `current()` method instead.

## Models
- Entities: `@freezed` immutable classes in `domain/`. Use enums for closed sets (Medium, FactType).
- Freezed models: `const factory({...}) = _X;` / `const factory valid(...) = X;` and `const new _();` (Dart 3.14 syntax, works with freezed 4).
- IDs: `String` UUID v4 (`uuid` package) generated in the domain/repository layer.

## Constructors
- Dart 3.14 style: `const new({super.key});` instead of repeating the class name (lint `unnecessary_type_name_in_constructor`).

## Material
- Import `package:material_ui/material_ui.dart`. `package:flutter/material.dart` is deprecated since Flutter 3.47.

## Design tokens
- Theme-dependent values: `context.tokens.colors / .status / .accents.of(hue)` or `Theme.of(context)`.
- Theme-independent values: `AppSpacing`, `AppRadius`, `AppSizes`, `AppDurations`, `AppTypography` (static). The brand
  gradient follows the colour theme: `context.tokens.gradient` (ADR-0029), not `AppGradients.brand`.
- Never edit `app_tokens.dart`; change `shared/design-tokens/tokens.json` and regenerate. Contrast is tested.
- Components take a `testId` and wrap themselves in `TestId` (Key + semantics identifier).
- Design-system widgets never import feature code: features map their domain types to design-system enums
  (e.g. contact status → `StatusBadgeKind`, circle color → `AccentHue`).
- User-entered text (names, circle names) is never uppercased (it breaks Greek accents).

## Screen readers
- Icon-only buttons (`IconButton`, `FloatingActionButton`, `PopupMenuButton`) get their spoken name from the icon: `Icon(icon, semanticLabel: l10n.x)` (a tooltip with the same text is optional and visual only, ISSUE-015). A menu that shows text gets `Semantics(label: ..., excludeSemantics: true)`.
- `showDatePicker` / `showTimePicker` take `builder: keepTooltipSemantics`.
- An abbreviated date on screen ("Sun 6", "Fri, Mar 14") gets a spoken label in full: `SpokenText`, `AppFilterChip.semanticLabel`, or the `spoken: true` variants of the date helpers (ISSUE-016).
- In tests, go back with `pageBack(tester)` (helpers/settle.dart), not `tester.pageBack()`.

## Snackbars
- Show them with the messenger of the page's own context (`ScaffoldMessenger.of(context)`, captured before `await`).
  The shell wraps the tab pages in their own `ScaffoldMessenger`, so the page's Scaffold places them and moves its FAB.
- A screen whose result the caller announces in a snackbar returns only once it has fully closed (`route.completed`);
  otherwise the message shows in both scaffolds while it slides away (ISSUE-018).

## Logging
- `AppLogger` only. `AppLogger.error` sends the error to the debugger and prints one line with the error's kind
  (type, SQLite code) to the device log in every build, so `adb logcat -s flutter` shows why something failed
  (ISSUE-017). Never put personal data or secrets in the message; never pass an error whose text could hold them
  as `error:` (an ATTACH error holds the backup password: log its code in the message instead).

## Forms
- Validate and read field values **inside the Save handler**, never in a closure built from values captured at build
  time (`onPressed: isValid ? _save : null`).
- Leaving a form with changes asks to discard (`PopScope` + dialog); saving sets a "leaving" flag first.

## Text inputs (owner, 2026-12-13)
- **Anything that searches or filters as you type uses `AppSearchField`**, never `AppTextField` / `TextField`. It
  waits for a 300 ms pause in typing (`appSearchDebounce`), searches at once on the keyboard's search key, and has a ✕
  at the far right that clears the text. `check_rules` (`search-field`) flags a search key or search icon on any
  other field.
- Other inputs (forms) don't debounce: they act on Save. Any other input that does work on every keystroke (a lookup,
  a count) waits `appSearchDebounce` too.
- Widget tests run searches at once: `pumpApp` / `pumpCirclesApp` wrap the app in `SearchDebounce(duration:
  Duration.zero)`. Test the wait itself only in the component's own test.

## Strings & l10n
- All user-facing text in `/shared/i18n/app_en.arb`, accessed via `context.l10n` (Greek `app_el.arb` later). Keys are `feature_context_meaning`.

## Lints
`very_good_analysis` + project rules in `analysis_options.yaml` (`public_member_api_docs` off: app code, not a library). Zero warnings policy.

_Add new conventions here when a pattern repeats twice. Don't let the third occurrence invent its own style._
