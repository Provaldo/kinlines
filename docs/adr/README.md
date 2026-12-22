# Architecture Decision Records

Create new ones from [`0000-template.md`](0000-template.md) (or with `/adr`). Number sequentially; never renumber.
**Proposed** = drafted by Claude, awaiting owner approval. **Accepted** = binding.

| ADR | Title | Scope | Status |
|---|---|---|---|
| [0001](0001-record-architecture-decisions.md) | Record architecture decisions | Process | Accepted |
| [0002](0002-flutter-for-v1.md) | Flutter (Dart) for the first implementation | Product | Accepted |
| [0003](0003-local-first-data.md) | Local-first, encrypted on-device data; sync later | Product | Accepted |
| [0004](0004-monorepo-framework-agnostic-docs.md) | Monorepo with framework-agnostic docs and shared assets | Process | Accepted |
| [0005](0005-platforms-and-ios-cloud-builds.md) | Android + iOS from the start; iOS built in the cloud | Process | Accepted |
| [0006](0006-github-and-ci.md) | Private GitHub repository + GitHub Actions CI | Process | Accepted |
| [0007](0007-flutter-architecture-feature-first.md) | Feature-first layered architecture | Flutter | Accepted |
| [0008](0008-riverpod-state-management.md) | Riverpod for state management and DI | Flutter | Accepted |
| [0009](0009-drift-encrypted-database.md) | drift (SQLite) with SQLCipher encryption | Flutter | Accepted |
| [0010](0010-design-tokens-and-design-system.md) | Design tokens + in-app design system | Product + Flutter | Accepted |
| [0011](0011-testing-tools.md) | Testing tools | Product + Flutter | Accepted |
| [0012](0012-lints-and-static-analysis.md) | Lints and static analysis | Flutter | Accepted |
| [0013](0013-accessibility.md) | Accessibility standard and enforcement | Product + Flutter | Accepted |
| [0014](0014-localization.md) | Localization (i18n) and future translations | Product + Flutter | Accepted |
| [0015](0015-local-notifications.md) | Local notifications for reminders | Product + Flutter | Accepted |
| [0016](0016-phone-contacts.md) | Reading phone contacts | Product + Flutter | Accepted |
| [0017](0017-opening-other-apps.md) | Opening the phone's apps for quick actions | Product + Flutter | Accepted |
| [0018](0018-phone-number-region.md) | The country used for phone numbers | Product + Flutter | Accepted |
| [0019](0019-contact-exchange.md) | Exchanging contact cards (QR, share sheet, incoming files) | Product + Flutter | Accepted |
| [0020](0020-app-lock.md) | App lock: biometrics, PIN and hiding from recent apps | Product + Flutter | Accepted |
| [0021](0021-backup-format.md) | Backup file format and saving / opening files | Product + Flutter | Accepted |
| [0022](0022-tour-sandbox.md) | Onboarding tour: real pages in a sandbox with sample data | Product + Flutter | Accepted |
| [0023](0023-on-device-usage-counts.md) | On-device usage counts, shared only by the user | Product + Flutter | Accepted |
| [0024](0024-usage-reports-to-own-endpoint.md) | Usage reports sent by the app to our own endpoint | Product + Flutter + service | Accepted |
| [0025](0025-usage-api-tooling.md) | Usage API: TypeScript, Wrangler and Vitest | Service | Accepted |
| [0026](0026-app-name-kinlines.md) | The app is named Kinlines | Product + Flutter + service | Accepted |
| [0027](0027-swipeable-tab-container.md) | Tabs in a swipeable pager | Product + Flutter | Accepted |
| [0028](0028-crash-reports.md) | Crash reports kept on the phone, sent only by the user | Product + Flutter + service | Accepted |
| [0029](0029-colour-themes-in-tokens.md) | Colour themes in the design tokens | Product + Flutter | Accepted |
