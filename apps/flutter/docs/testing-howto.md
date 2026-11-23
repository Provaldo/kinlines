# Testing how-to (Flutter)

Strategy: `docs/engineering/testing-strategy.md`. This page covers the mechanics.

- **Unit (domain):** plain `test()`. Build entities with test factories in `test/helpers/factories.dart`.
  Control time with `withClock(Clock.fixed(...), () { … })`.
- **Repository:** `AppDatabase(NativeDatabase.memory())`, exercise the real drift queries.
- **Migrations:** drift `schema dump` + generated `SchemaVerifier` tests for every version step.
- **Widget:** `pumpApp(widget, overrides: [...])` helper in `test/helpers/pump_app.dart` wraps the widget in
  `ProviderScope` + theme + l10n. Find by `find.byKey(const Key('btn-save'))`.
- **Golden (alchemist):** `goldenTest('AppButton variants', …)` in `test/core/design_system/`. Update with
  `flutter test --update-goldens` **only intentionally**, and review the PNG diff in the PR.
- **E2E:** Maestro flows in `/e2e/maestro`; build and install the dev flavor first.

- **Encryption:** `test/core/database/encrypted_executor_test.dart` proves the bundled SQLite is SQLCipher and the file
  on disk is unreadable without the key. The "hmac check failed" log lines in that test are expected.

Helpers so far: `test/helpers/pump_app.dart`. (`factories.dart` arrives with the first entities in M1.)
