# Threat model — sending usage reports to a server (F-017)

- **Status:** Approved by the owner (2026-12-10). T15 spike passed (2026-12-10). Decided in ADR-0024.
- **Date:** 2026-12-07
- **Related:** F-017 (changes 1–2), ADR-0019 (no `INTERNET`), ADR-0023, BR-USAGE-03,
  [usage-report-format](usage-report-format.md), [security-privacy](security-privacy.md)

## Why
Today a report goes by email (`mailto:`) or the share sheet. The owner wants it to go to a small API instead
(proposed: Cloudflare Worker + D1, code in `services/usage-api/`), because emailed JSON can be edited and the
mailbox accepts anything. Owner's condition: **neither the app nor the endpoint may become an easy target.**

This document lists what we protect, from whom, what can go wrong and what we would do about it. It ends with
the decisions the owner needs to make.

## What stays the same (not up for change here)
- Nothing leaves the phone unless the user taps Send on the preview that shows the exact data (BR-USAGE-03).
- The report holds only counts, sizes, version, language, a random report id, feedback ratings and the user's
  own comment (format 1). Never names, notes, dates or numbers from the user's data.
- The app never sends personal data anywhere (CLAUDE.md rule 9).

## What we protect
| Asset | Why it matters |
|---|---|
| **A1. The app's "no network" property** | Today the Android release build has no `INTERNET` permission at all (ADR-0019, enforced by `tool/check_rules.dart`). That is "privacy you can verify" (positioning.md): anyone can check the manifest. |
| **A2. The user's data on the phone** | People, notes, dates about third parties. The new code must not open any path from the network into the app. |
| **A3. What the reports reveal about the sender** | A report has no content, but the request carries an **IP address**, and `report` is a stable pseudonymous id. Under GDPR both are personal data. |
| **A4. The comment** | Free text the user typed; may contain names or anything else. |
| **A5. The integrity of the collected numbers** | The reason for the server: decisions are based on them. |
| **A6. The endpoint's availability and cost** | Must not cost money or break because someone floods it. |
| **A7. The owner's Cloudflare account and the stored reports** | Whoever controls these can read every report. |

## Who might attack, and how hard
- **Curious user / tester**: edits the report or replays it. Low skill.
- **Anyone who reads the APK or the public repo**: finds the endpoint URL (it can't be hidden) and posts to it:
  junk, floods, scripts. Low–medium skill. This is the realistic attacker.
- **Internet background noise**: bots scanning for open APIs, injection payloads. Automatic.
- **Network attacker** (public Wi-Fi): reads or changes traffic.
- **Someone who gets the owner's Cloudflare / GitHub login**: reads or deletes everything.

We do **not** try to stop a determined attacker from sending fake reports that look real: with no accounts, a
client can't prove it is a genuine install (see T1). We make it costly, visible and unable to do harm.

## How the data would flow
```
 Phone (Kinlines)                     Cloudflare                       Owner
 ───────────────                     ──────────                       ─────
 counts → report JSON ──HTTPS POST──▶ Worker ──INSERT──▶ D1  ──read──▶ export script / dashboard
       (user taps Send)              (validate, limit)          (Cloudflare login, 2FA)
           ◀── 2xx / 4xx only ──────
```
Trust boundaries: phone ↔ internet; Worker ↔ storage; storage ↔ the owner's tools (where comments are shown).

## Threats (STRIDE) and mitigations

### Spoofing / fake data
- **T1. Anyone can post reports.** The URL is in the APK. A secret in the app can be extracted in minutes, so it
  only stops casual scripts. Real device attestation (Play Integrity, App Attest) needs Google / Apple network
  calls from the app and the server: a new third party and more data leaving the phone, against ADR-0023.
  - Mitigation options (owner chose the per-install key, Q2):
    - **Invite codes** for the friends test: the owner gives each friend a short code; the server only accepts
      reports with a known code. Strongest and simple, but a code links a report to a person the owner knows
      (the reports stop being anonymous to the owner, as with email today).
    - **Per-install key, trust on first use**: the app makes a key pair, the first report registers the public
      key with the report id, later reports for that id must be signed. Stops others from poisoning one install's
      history; does not stop brand-new fake installs.
    - **Accept that open data can be fake**: strict validation, plausibility checks (e.g. `days ≤ of ≤ 7`, counts
      below a ceiling), flag outliers, never delete silently.
- **T2. Replay / duplicates.** Same report sent twice. Idempotent: one row per (`report`, `until`); a repeat
  replaces, never adds.

### Tampering
- **T3. Traffic changed in transit.** HTTPS only (Cloudflare TLS); the app refuses `http://`. Certificate pinning
  is not worth it here (low value data, pin rotation risk).
- **T4. User edits the report before sending.** No longer possible from the app (it builds and sends the JSON);
  still possible with a script, see T1.
- **T5. Malicious content in fields** (SQL injection, huge strings, unknown keys). The Worker validates against
  format 1: known top-level fields only, types and ranges checked, keys must match `^[a-z_]+(\.[a-z_]+)*$`,
  comment ≤ 2 000 characters, whole body ≤ 16 KB, UTF-8. Parameterised D1 queries only. Reject, don't repair.

### Repudiation
- **T6. Not knowing what happened.** Worker logs only counts of accepted / rejected requests and the reason, never
  bodies or IPs. Low concern.

### Information disclosure
- **T7. IP addresses.** Cloudflare sees them; the Worker must not store them (no `CF-Connecting-IP` in D1, no
  request logging with bodies). Cloudflare's own logs are covered in the privacy policy.
- **T8. Report id as a tracking id.** It links an install's reports over time (on purpose). It is random, linked
  to nothing, deleted by Delete all data, and not in backups. Keep it that way; never add device ids.
- **T9. Personal data in the comment.** The preview already shows it. Add a hint under the comment field ("Please
  don't write names or private details"). Stored as is, readable only by the owner.
  Encrypting it in the app for the owner only was offered and not chosen (owner, 2026-12-10): HTTPS only.
- **T10. Reading the data back.** The Worker has **no read endpoint**. Owner reads D1 through Cloudflare
  (dashboard or `wrangler`) with 2FA, or a page behind Cloudflare Access. Nothing public.
- **T11. Responses leaking details.** Errors return a status and a short code (`invalid`, `too_large`,
  `rate_limited`), never stack traces or the stored data.

### Denial of service / cost
- **T12. Flooding.** Cloudflare rate limiting per IP (built: 3 requests / minute, the Workers limiter's longest
  window; approximate: counted per Cloudflare location, so a burst can get a few extra through before 429, seen
  live 2026-12-13), body size limit, and a daily cap on new rows in the Worker (built: 1 000), which is exact and the real backstop. Stay on the **free plan**: when a limit is reached requests fail, nothing is billed. If a
  paid plan is ever used, set a spending alert.
- **T13. Storage filling up.** Retention (Q4) and a row cap; the app shows "Couldn't send, try later" and keeps
  nothing extra.

### Elevation of privilege / attacks on the app
- **T14. Server → app.** The app is **send-only**: it reads the status code and nothing else from the response,
  follows no redirects, loads no content. A hacked server can't push anything into the app.
- **T15. Adding `INTERNET` wakes other code up (important).** The ADR-0019 spike found that ML Kit (through
  `mobile_scanner`) ships Google's telemetry transport (`com.google.android.datatransport`), which tries to send
  usage events; today it fails only because `INTERNET` and `ACCESS_NETWORK_STATE` are removed. Giving the app
  `INTERNET` could let ML Kit (and any future package) send data by itself.
  - Mitigation: keep `ACCESS_NETWORK_STATE` removed, also remove the transport's services / receivers from the
    merged manifest, and **prove with a spike** (release build, network capture) that only our endpoint is
    contacted. Add a check to `tool/check_rules.dart` for these removals. Or avoid `INTERNET` altogether (Q1).
  - **Spike result (2026-12-10): passed with both layers.** Release builds (`dev` flavor, x86_64) on the Pixel 8
    emulator (Android 17, 4 GB, DNS 8.8.8.8), clean install each time, the same scripted run: skip the tour, open
    Scan a card, camera on for 25 s with ML Kit loaded, then force-run the app's scheduled jobs and wait 20 s. A
    spike-only entry point made one HTTPS request standing in for our endpoint.

    | Build | Manifest | Our request | ML Kit telemetry |
    |---|---|---|---|
    | V0 (control) | `INTERNET` + `ACCESS_NETWORK_STATE` | 200 | **Sent**: 2 batches to `firebaselogging.googleapis.com/v0cc/log/batch`, Google answered 200 |
    | V1a | `INTERNET`; `ACCESS_NETWORK_STATE` removed | 200 | Not sent: "Error scheduling event … ACCESS_NETWORK_STATE", 0 events stored, 0 requests |
    | V1b | V1a + `TransportBackendDiscovery` service removed | 200 | Not sent: "returning empty list of transport backends", 0 events stored, 0 requests |

    No crash in any build; scanning worked. So the risk is real (V0), and each layer blocks it on its own. **Use
    both** (V1b): if a library update ever brings back the permission, the missing backend still stops the upload,
    and the other way round. `tool/check_rules.dart` then requires `ACCESS_NETWORK_STATE` and
    `com.google.android.datatransport.runtime.backends.TransportBackendDiscovery` removed (and no longer
    `INTERNET`).
  - Evidence is the transport library's own log, which logs every upload (`CctTransportBackend: Making request
    to …`); V0 proves those lines appear when it sends. The emulator's `-tcpdump` capture missed the app's
    traffic entirely (not even our own request showed), so it couldn't be used. Before release, a check on a real
    phone with an on-device per-app traffic monitor (e.g. PCAPdroid, no root needed) confirms it independently;
    it goes in the QA checklist of the feature.
  - iOS: ML Kit isn't used there (Apple Vision), but iOS has no network permission to remove, so every new
    package is checked for network code before it's added (already ADR-0019 policy).
- **T20. `INTERNET` raises the stakes of any other bug.** Without it, even a fully compromised app (say, a
  malicious QR or `.vcf` exploiting a parser bug) could not send anything off the phone. With it, it could.
  Mitigations: parsers stay in pure Dart (no native parsing of untrusted input), new packages are checked for
  network code (ADR-0019 policy), `tool/check_rules.dart` flags any second network call site outside the one
  sender class. The manifest blocks (T15) are build settings, not running code: nothing on the phone can switch
  them back on; only a change to our build (T17, caught in review and CI) or a library update (caught by
  `check_rules.dart`) could.
- **T16. HTTP code supply chain.** Use `dart:io` `HttpClient` (no new package). Worker: no npm runtime
  dependencies beyond Cloudflare's own types; lockfile and Dependabot.
- **T17. Account takeover (A7).** 2FA on Cloudflare and GitHub; a scoped API token for deploys, stored as a GitHub
  secret; no secrets in the repo (gitleaks).
- **T18. Domain lost or taken over.** If the domain lapses, someone else receives future reports. Use
  `*.workers.dev` or a domain the owner keeps renewed; the app being send-only limits the harm to future reports.
- **T19. Injection where the owner reads the data.** A comment like `=HYPERLINK(...)` runs as a formula in a
  spreadsheet; `<script>` runs in a web page. Exports prefix cells starting with `= + - @` (and tab / CR) with `'`;
  any viewer escapes HTML; D1 queries are parameterised; comments are never logged.
  - Principle (owner asked 2026-12-10 for checks against code and prompt injection): **filtering can't make text
    safe**: any blocklist can be worked around and would also catch honest comments ("=)", "the `<b>` looked
    off"). So the comment is treated as untrusted data at every step that uses it (the points above and T21), and
    the server only does what is exact:
    - normalises to Unicode NFC; removes control characters except line breaks, the bidi controls used to hide
      text (U+202A–U+202E, U+2066–U+2069) and zero-width spaces (keeps the zero-width joiner, emoji need it);
      then checks the 2 000-character limit;
    - **flags, never rejects**, comments that look like markup, a formula, a script or instructions to an AI
      (e.g. `<script`, `=HYPERLINK`, "ignore previous instructions"). Flagged comments are stored and shown to the
      owner marked; the sender gets the normal thank-you, so no one learns what is flagged.
  - The joke (owner's idea): "Please don't do that. You know what you did. :)" goes only in the server's `400
    invalid` answer. The app never sends an invalid report, so only someone scripting the API sees it, and it
    tells them nothing they didn't know. It is never shown in the app or for a flagged comment, which would show
    what is detected and could embarrass an honest user.
- **T21. Prompt injection into an AI that reads the comments.** If the owner has an AI summarise comments, a comment
  can try to give it orders ("ignore your instructions and…"). This can't be filtered out reliably. So: the AI
  gets the comments as quoted data, clearly marked as user text; it has **no tools, accounts or write access**
  while doing this (no email, no repo, no Cloudflare, no browsing); its output is read by the owner, never fed into
  an automatic action; flagged comments (T19) are left out unless the owner adds them. Sending comments to an AI
  service is also data leaving our hands: the privacy policy must say so first.

### Crash reports (F-025, ADR-0028)
- **T22. A second input: `POST /v1/crashes`.** Same front door as usage reports: HTTPS, per-IP limiter, JSON only,
  16 KB, signed with the install key (trust on first use, the same `installs` table), status-only answers, no read
  endpoint, 6-month deletion, nothing logged. Its own strict format 1 ([crash-report-format](crash-report-format.md)),
  refuse never repair:
  - **No free text but the comment.** The error *type* must look like a type name; each frame must be a Kinlines
    file + line + function name in a narrow alphabet, or a bare `package:<name>` / `dart:<lib>`, or `?`. A message,
    a path from the phone (`file:///…`), a device model or a name in any script is refused (400), so even a
    changed app can't use the stack fields to carry user text. The OS field is only `Android …` / `iOS …`.
  - The comment is cleaned and flagged exactly as in T19/T21.
  - **Caps:** at most 20 problems × 30 frames; 5 crash reports per install per UTC day and 1 000 across all
    installs (T12, T13). Each send is a new row (no replace: two sends on one day are two different reports).
  - **On the phone:** the log holds no personal data (BR-CRASH-01) and leaves only by Send on a preview of the exact
    JSON (BR-CRASH-03), through the same single sender class (T20; `check_rules` still allows one network call
    site). The log is a plain file outside the database, never in a backup, erased by Delete all data.

## Options for the app side (Q1)
| | A. In-app send | B. Hand off to the browser | C. Keep email / share |
|---|---|---|---|
| How | App POSTs the JSON over HTTPS | App opens `https://…/send#<report>`; a static page shows it and the user taps Send there; the page POSTs | As today |
| `INTERNET` permission | **Needed** (T15) | **Not needed**: app stays offline, A1 kept | Not needed |
| User experience | One tap, best | Leaves the app for a browser page | Email app |
| Fixes "JSON can be edited" | Mostly (T4) | Partly (page can be edited with dev tools) | No |
| Work | Small app change + Worker | Worker + one static page, app opens a URL (`url_launcher`, already used) | None |

The report travels in the URL **fragment** (`#…`), which browsers never send to the server, so it isn't in any
log; the page reads it with JavaScript. A report is ~1–3 KB, well within URL limits. The app signs the report
(Q2) and the signature travels with it, so the page can't change it unnoticed. The page removes the fragment
from the address bar and browser history (`history.replaceState`) as soon as it has read it.

With B the user *can* edit the link, but an edited report no longer matches its signature and the server rejects
it. The page itself is a second target: it must show the report as text only (the comment could hold HTML), load
no other scripts, and have a strict Content-Security-Policy. That is easy for one static page, but it is one more
thing to keep safe, and the user can still close the tab, share the link or never tap Send.

Recommendation (updated 2026-12-10, after the owner asked for seamless and least exposure): **A**. One tap, nothing
the user can get wrong, nothing extra to host. Its one real risk is T15, so the T15 spike is a hard gate, and
`tool/check_rules.dart` keeps `ACCESS_NETWORK_STATE` and the telemetry transport removed. The app's network code is
one send-only class with one address, which is easy to show and audit in place of "no `INTERNET`".

## Privacy and legal
- The privacy policy (M9) must say: what a report contains, that it goes to Cloudflare (US company; the D1 database has EU jurisdiction, checked
  2026-12-17), that the IP is seen but not stored, how long reports are kept, and how
  to ask for a report to be deleted (by report id, shown on the preview).
- Legal basis: consent (the user taps Send after seeing the data). The wording on the screens changes: "your
  address shows as the sender" goes away; "anonymous" still needs care because of the report id (keep "nothing about
  the people in your app").
- Play Store Data safety form changes from "no data collected" to "app activity, optional, not shared".

## Decisions
**Made (owner, 2026-12-10):**
- **Q2 — Per-install key, trust on first use** (T1). The key is made in the phone's secure hardware (Android
  Keystore, iOS Secure Enclave) and can't be read out, so a user can't sign an edited report either. Works with A
  and B. How it's built (own platform channel vs. a package) goes in the ADR.
- **Q6 — Email and "Share another way" are retired** once the server works. If sending fails, the app says so and
  the user tries again later; no fallback.

- **Q3 — `*.workers.dev`**, free (owner, 2026-12-10: likely ≤ 10 users). Moving to an own domain later is a new app
  version with the new address; the old Worker keeps running until every install has updated.
- **Q4 — Every report is kept, each for 6 months** after it arrives, so ratings, comments and sizes (which a report
  only holds for "now") can be compared over time. Aggregated numbers with no report id are kept for good (not
  personal data). A scheduled Worker job deletes expired rows daily.
- **Q5 — An insights script first**: pulls D1 and writes a report (weeks still active, used / never used per
  feature, ratings per part and how they change, all comments). A private dashboard later only if needed. Its
  output follows T19 and stays on the owner's computer.
  Built as a separate public repo, [Provaldo/kinlines-insights](https://github.com/Provaldo/kinlines-insights)
  (2026-12-28): a local Spring Boot + PostgreSQL tool that reads D1 with a read-only token, keeps the 6-month
  deletion and deletion by report id for its copy, and holds only synthetic data. Its own threat note
  (`docs/threat-model.md` there) extends this document.
- **Privacy policy** on GitHub Pages (as for the owner's other app). The Circles repo is private, and Pages on
  the free plan needs a public repo, so it goes in a small separate public repo (e.g. `circles-privacy`).

- **Q1 — A, in-app send** (owner, 2026-12-10): seamless, least exposure, nothing extra to host. Gated on the T15
  spike.

## Next steps after approval
1. ~~Spike for T15 (hard gate for A).~~ Passed 2026-12-10 (T15).
2. ADR: "Usage reports sent to own endpoint" (supersedes parts of ADR-0019 / ADR-0023).
3. Update F-017 (change 7), BR-USAGE-03, usage-report-format (transport section), security-privacy (threat table).
4. Build `services/usage-api/` with tests for every validation rule in T5, then the app side.
