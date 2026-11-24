# Testing how-to (Flutter)

Strategy: `docs/engineering/testing-strategy.md`. This page covers the mechanics.

- **Unit (domain):** plain `test()`. Build entities with test factories in `test/helpers/factories.dart`.
  Control time with `withClock(Clock.fixed(...), () { … })`.
- **Repository:** `AppDatabase(NativeDatabase.memory())`, exercise the real drift queries.
- **Migrations:** `dart run drift_dev make-migrations` snapshots each version in `drift_schemas/` and generates
  `test/drift/app_database/migration_test.dart` (every version pair) — add a data test per step there.
- **Fakes:** in-memory repositories live in `test/helpers/fake_*_repository.dart` (e.g. `FakeCirclesRepository`);
  override the repository provider with them in widget tests.
- **Widget:** `pumpApp(widget, overrides: [...], themeMode:, settle:)` (use `settle: false` with spinners) helper in `test/helpers/pump_app.dart` wraps the widget in
  `ProviderScope` + theme + l10n. Find by `find.byKey(const Key('btn-save'))`.
- **Golden (alchemist):** `test/core/design_system/components/components_golden_test.dart`, one file per component ×
  light / dark / dark at 2× text. Update with `flutter test --update-goldens test/core/design_system` **only
  intentionally**, and review the PNG diff in the PR. `goldens/ci/` (text drawn as blocks, OS-independent) is committed
  and checked on Linux only (CI); `goldens/windows|macos|linux/` (real fonts) are local previews and git-ignored.
  Windows renders the block text's edge differently (a whole pixel column, >1% on small images), so CI goldens are
  rendered on Linux too (`test/flutter_test_config.dart`):
  - **Changed golden:** push; the failed run uploads `golden-failures` (`gh run download <run> -n golden-failures`);
    commit its `*_testImage.png` as the golden after checking it shows the intended change.
  - **New golden or many changes:** run the CI workflow by hand with **Update CI goldens**
    (`gh workflow run ci.yml -f update_goldens=true --ref <branch>`), download the `ci-goldens` artifact and commit
    it into `goldens/ci/`.
- **Async after taps:** some actions do async work without scheduling frames (e.g. saving an interaction looks up
  due follow-ups), which `pumpAndSettle` does not wait for. Use `settleAsync(tester)` (`test/helpers/settle.dart`).
- **Accessibility:** call `usePhoneViewport(tester)` first (412×915 like a Pixel 8; the 800×600 default puts
  content under the bottom navigation and the pixel-based contrast check then measures the bar), then
  `expectMeetsA11yGuidelines(tester)` (`test/helpers/a11y.dart`) in every component and screen
  test: tap targets (Android + iOS), labeled tap targets, text contrast. Token contrast pairs are unit-tested in
  `test/core/design_system/tokens/contrast_test.dart`.
- **Large text:** 200% tests set `tester.platformDispatcher.textScaleFactorTestValue = 2` **and** call
  `usePhoneViewport(tester)`; at the default 800 px width overflows don't show (ISSUE-007).
- **E2E:** Maestro flows in `/e2e/maestro`; build and install the dev flavor first.

- **Encryption:** `test/core/database/encrypted_executor_test.dart` proves the bundled SQLite is SQLCipher and the file
  on disk is unreadable without the key. The "hmac check failed" log lines in that test are expected.

Helpers so far: `test/helpers/pump_app.dart`. (`factories.dart` arrives with the first entities in M1.)
