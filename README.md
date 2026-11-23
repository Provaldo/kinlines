# Circles

> Keep your people close. A private, local-first app to nurture friendships, family ties, romance and professional
> relationships — so no relationship fades just because life got busy.

**Status:** M0 — Foundation (pre-alpha). Working name.

## What it does
- **Your people, organized in circles** — Close Friends, Friends, Acquaintances, Flirts, Romantic, Family, Business (customizable).
- **Remember what matters** — nicknames, inside jokes, dreams, fears, occupation, education, habits, important people, important dates.
- **Interaction log** — when you last talked and how (call, message, social media, in person).
- **Follow-ups** — "talk to Maria next Friday — ask about her interview".
- **Communication goals** — e.g. close friends twice a week, acquaintances monthly + birthdays; see who's overdue.
- **One-tap reach out** — call, SMS, WhatsApp or email via your phone's apps; link to phone contacts.
- **Private by design** — data stays on your device, encrypted. No account needed.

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

Getting started: [docs/engineering/setup.md](docs/engineering/setup.md).
