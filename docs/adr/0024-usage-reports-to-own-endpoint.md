# ADR-0024 — Usage reports sent by the app to our own endpoint

- **Status:** Accepted
- **Date:** 2026-12-10
- **Deciders:** Owner (threat model decisions 2026-12-10)
- **Scope:** Product + Flutter + service
- **Amends:** ADR-0019 (the release app may now use `INTERNET`), ADR-0023 (how a report leaves the phone),
  ADR-0003 ("no network code in v1")

## Context
F-017 reports go by email (`mailto:`) or the share sheet: the JSON can be edited, the mailbox accepts anything, and
the user leaves the app. The owner wants reports to reach a small API instead, without making the app or the
endpoint an easy target. The threat model ([usage-api-threat-model](../engineering/usage-api-threat-model.md),
approved 2026-12-10, T1–T19) and the T15 spike (passed 2026-12-10) are the basis for this decision.

## Options considered
1. **App sends the report itself (HTTPS POST)**: one tap, the user can't edit or half-finish it, nothing extra to
   host. Needs `INTERNET`, which lets libraries send by themselves too: the T15 spike showed ML Kit's telemetry
   does, and that two manifest removals stop it.
2. **Hand-off to a browser page** (report in the URL fragment): the app keeps no `INTERNET`. But the user leaves
   the app, can close or share the page, and the page is a second thing to secure.
3. **Keep email / share sheet**: no work, but none of the problems are solved.

## Decision
**Option 1** (owner, 2026-12-10).
- **Server:** a Cloudflare Worker + D1 on `*.workers.dev`, free plan, code in `services/usage-api/`. Write-only (no
  read endpoint); strict format-1 validation; per-IP rate limit and daily insert cap; IPs never stored; each report
  deleted 6 months after it arrives (daily scheduled job), anonymous totals kept.
- **Authenticity:** a per-install **ECDSA P-256 key** made in secure hardware (Android Keystore, iOS Secure Enclave)
  through the existing `app.kinlines/device` channel: no new package. The first report registers the public key
  with the report id (trust on first use); every report is signed and the Worker rejects a bad signature.
- **App:** one send-only class on `dart:io` `HttpClient` (no new package): HTTPS only, one fixed address, no
  redirects, reads only the status code. It runs only when the user taps Send on the preview (BR-USAGE-03).
- **Android manifest:** `INTERNET` allowed; `ACCESS_NETWORK_STATE` and
  `com.google.android.datatransport.runtime.backends.TransportBackendDiscovery` stay removed (both layers, T15).
  `tool/check_rules.dart` enforces both, and that no network call exists outside the sender class (T20).
- **Encryption:** HTTPS in transit only (owner, 2026-12-10). The Worker reads and validates the report and D1
  stores it readable (Cloudflare encrypts its storage; confirm when building). Encrypting the comment or the
  whole report in the app with the owner's public key was considered and not chosen: the data is low-risk, and
  the server must read it to validate it. Revisit if reports ever carry more than counts and a short comment.
- **Email and "Share another way" are retired**; a failed send says so and the user retries later.

### Where the server runs (added 2026-12-10)
Needs: free with no card at ~10 users; nothing for the owner to patch; a database in the same account; rate limits
and a scheduled job built in; few moving parts for an owner new to running servers.

| Host | Why not chosen |
|---|---|
| **Cloudflare Workers + D1** (chosen) | Meets all of the above on the free plan; over the limits it stops, it doesn't bill. |
| Firebase (Functions + Firestore) | Functions need the paid Blaze plan with a card; pulls toward Google SDKs, the telemetry T15 blocked. |
| Supabase | Free projects pause after a week idle, bad for rare reports; larger surface (auth, public DB API). |
| AWS Lambda + DynamoDB | Card required; IAM easy to get wrong; a setup mistake can cost money. |
| Google Cloud Run / Azure Functions | Same as AWS: card, billing setup, many settings. |
| Vercel / Netlify functions | Website hosts; need a separate database service and a second account. |
| Deno Deploy | Closest alternative; its database (Deno KV) is less mature than D1. |
| Own VPS (~€4–5/month) | The owner becomes the system administrator (updates, firewall, certificates, backups); largest surface. |

Trade-offs of the choice: one vendor (a free-plan change would mean moving); `workers.dev` is blocked by some
strict networks; data kept in the EU (D1 created with `--jurisdiction eu`; Cloudflare named as a processor in the privacy policy). Moving is cheap: only
`src/store.ts` (database) and `src/index.ts` (entry point) are Cloudflare-specific; validation, signatures and
comment checks are web-standard code, and the app only changes its one address.

## Consequences
- Positive: one tap; reports can't be edited or forged for an existing install; no new package; no data stored
  that identifies a person.
- Negative / trade-offs: the release app has `INTERNET`, so "the manifest shows no network" is replaced by "one
  send-only class, one address"; brand-new fake installs can't be stopped without accounts (T1); a server to run.
- Follow-ups: F-017 change 7 (spec, ACs), BR-USAGE-03, usage-report-format (transport, signature),
  security-privacy (threat table), privacy policy on GitHub Pages and Play Data safety (M9); a real-phone check
  with a per-app traffic monitor in `docs/qa/F-017.md`; the insights script.
