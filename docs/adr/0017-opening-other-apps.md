# ADR-0017 — Opening the phone's apps for quick actions

- **Status:** Accepted
- **Date:** 2026-11-24
- **Deciders:** Owner
- **Scope:** Product + Flutter

## Context
F-011 opens the dialer, SMS, email and chat apps (WhatsApp, Viber, Signal, Telegram, Instagram, Messenger, Facebook,
LinkedIn) for a person, and shows only the apps installed on the user's phone (owner request 2026-11-24). Android 11+
hides other apps unless the app declares which ones it queries (`<queries>` in the manifest); iOS requires the URL
schemes to be listed in `LSApplicationQueriesSchemes`.

## Options considered
1. **`url_launcher`** with each app's public link format (`tel:`, `sms:`, `mailto:`, `https://wa.me/…`,
   `viber://chat?number=…`, `https://signal.me/#p/…`, `tg://resolve?…`, `https://ig.me/m/…`, `https://m.me/…`, …) and
   `canLaunchUrl` to detect installed apps. The Flutter team's package; no network itself.
2. **Per-app SDKs**: heavy, many require accounts/keys and send data to the vendors.
3. **Android intents via a custom platform channel**: more precise app detection on Android, but two native code paths
   to maintain.

## Decision
Option 1:
- All link formats live in one pure, unit-tested `QuickActionLinks` module (one place to fix when an app changes its
  scheme). Numbers are normalized to international format first (BR-CONTACT-04).
- **Detection:** `canLaunchUrl` with the app's own scheme; Android `<queries>` and iOS `LSApplicationQueriesSchemes`
  list exactly the schemes we use (no broad `QUERY_ALL_PACKAGES`). Web links (`wa.me`, `ig.me`, `m.me`) are only shown
  when the app is detected, so we never send the user to a web page by surprise.
- **No data leaves the app** except what the user sees in the other app's chat screen (the number/handle in the link).
- Behind a `Launcher` interface, faked in tests (records URLs, simulates installed apps).
- `url_launcher` is added to `tech-stack.md` (status "in use") in the F-011 PR.

## Consequences
- Some apps change link formats over time; QA checks every app per release (docs/qa/F-011.md).
- iOS: if an app isn't listed in `LSApplicationQueriesSchemes`, it can't be detected — the list must grow with new apps.
- "Log this?" relies on the app being resumed (lifecycle), not on knowing the outcome of the call/message.
