# Kinlines

**Keep in touch.**

> Remember the little things about the people you care about. A private, local-first mobile app that helps you
> stay close to friends and family, so no relationship fades just because life got busy.

**Status:** in active development, used daily on a real phone (Android). Release preparation (brand, store listing) is
in progress. The app was called *Circles* until ADR-0026; the circles feature (groups of people) keeps that name.

**Platforms:** Android and iOS from one Flutter codebase. iOS builds run in the cloud (Codemagic).

<p align="center">
  <img src="docs/screenshots/01-reach-out.png" width="19%" alt="Reach out: who to reconnect with today and why">
  <img src="docs/screenshots/02-people.png" width="19%" alt="People: search, favorites and circle filters">
  <img src="docs/screenshots/03-upcoming.png" width="19%" alt="Upcoming: month calendar with reconnects and birthdays">
  <img src="docs/screenshots/04-profile.png" width="19%" alt="A person's profile: contact goal, birthday, reconnects, interactions">
  <img src="docs/screenshots/05-greek-dark.png" width="19%" alt="Reach out in Greek, dark mode">
</p>
<p align="center"><sub>Reach out · People · Upcoming · Profile · Greek, dark mode. Sample data from the dev build.</sub></p>

## What it does
- **Your people, in circles:** Close friends, Friends, Family, Business and your own. Turn a circle off or pause it.
- **Remember what matters:** facts, important people, birthdays, name days and other dates.
- **Reach out:** a daily list of who to reconnect with and why, with one-tap call, SMS, WhatsApp, Viber or email.
  It asks "Log this?" when you come back.
- **Plan ahead:** reconnects and dates in a month calendar; reschedule in one step.
- **Weekly ritual:** a Sunday "Plan your week" card to pick who to see this week.
- **Exchange contact cards:** your own cards as a QR code or vCard; scan or open cards you receive.
- **Private by design:** no account, no cloud, and the release app has **no internet permission**. The database is
  encrypted (SQLCipher), there's an optional biometric/PIN app lock, and backups are encrypted with a password.
- **Fully translated:** English and Greek (Greek search, name days).

## Engineering highlights
| | |
|---|---|
| **Architecture** | Feature-first clean architecture (domain / data / presentation), Riverpod for state and DI, go_router ([ADR-0007](docs/adr/0007-flutter-architecture-feature-first.md), [ADR-0008](docs/adr/0008-riverpod-state-management.md)) |
| **Data** | drift on SQLite + SQLCipher, 15 schema versions with tested migrations, key in the platform keystore, key rotation ([ADR-0003](docs/adr/0003-local-first-data.md), [ADR-0009](docs/adr/0009-drift-encrypted-database.md)) |
| **Testing** | 879 automated tests: pure domain rules tested by ID (`BR-…`), widget tests, golden tests (Linux CI), an accessibility sweep (pages × languages × themes), Maestro end-to-end flows ([testing strategy](docs/engineering/testing-strategy.md)) |
| **Design system** | Design tokens generated from [`shared/`](shared), Material 3 theming in light and dark, a component catalogue in Widgetbook ([ADR-0010](docs/adr/0010-design-tokens-and-design-system.md)) |
| **Accessibility** | WCAG 2.2 AA target, 200% text checks, screen-reader labels ([accessibility](docs/design/accessibility.md)) |
| **Native integration** | Phone contacts, local notifications, opening other apps, biometrics, QR scanning, Kotlin/Swift method channels for incoming files and device region ([ADR-0015](docs/adr/0015-local-notifications.md)–[ADR-0020](docs/adr/0020-app-lock.md)) |
| **Privacy & security** | No network at all in release builds, enforced by a CI check ([ADR-0019](docs/adr/0019-contact-exchange.md), [security & privacy](docs/engineering/security-privacy.md)) |
| **CI/CD** | GitHub Actions (format, analyze, tests, goldens, Android build), Codemagic for iOS on macOS ([release process](docs/engineering/release-process.md)) |
| **Process** | Specs with acceptance criteria before code, 22 architecture decision records, an issues log of real problems and their fixes, device QA logs |

More detail and interview notes: [docs/portfolio/skills-showcase.md](docs/portfolio/skills-showcase.md).

## How it was built
Every feature starts as a written spec ([`docs/product/features/`](docs/product/features)) with acceptance criteria
and business rules, gets approved, then is built test-first in a small pull request that must pass CI and a check on
a real device. Decisions that add a package or a pattern get an ADR first. The project is developed with an AI
coding assistant working under explicit project rules ([`CLAUDE.md`](CLAUDE.md)): I set the product direction,
write and approve the specs, review every change and test on my phone.

## Tech
Flutter · Dart · Riverpod · go_router · drift (SQLite + SQLCipher) · Material 3 + design tokens · Widgetbook ·
flutter_test / golden tests / Maestro · GitHub Actions · Codemagic. See [docs/adr](docs/adr/README.md) for why.

## Repository
| Path | Contents |
|---|---|
| [`docs/`](docs/README.md) | Framework-agnostic product, domain, design and engineering docs, ADRs |
| [`apps/flutter/`](apps/flutter) | Flutter app |
| [`shared/`](shared) | Design tokens, canonical DB schema, i18n source |
| [`e2e/maestro/`](e2e/maestro) | End-to-end test flows |

Product docs are framework-agnostic on purpose, so the app could be ported (e.g. to React Native) from the same specs.

Getting started: [docs/engineering/setup.md](docs/engineering/setup.md). Roadmap: [docs/product/roadmap.md](docs/product/roadmap.md).

## License
Copyright © 2026 Provaldo. All rights reserved. The source is public to read; see [LICENSE](LICENSE).
