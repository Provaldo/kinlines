# F-025 — Crash reports

- **Status:** In progress (approved by the owner 2026-12-16; built, waiting for the phone check)
- **Milestone:** M9 (release; store readiness checklist)
- **Personas:** P1 (and the friends test)
- **Related:** ADR-0028, ADR-0024 (endpoint, install key), F-017 (usage reports, preview), F-012 (lock), F-013
  (Delete all data), BR-CRASH-*, BR-USAGE-03

## Problem / user story
As the owner, I want to learn when Kinlines breaks on someone's phone, so that I can fix it; as a user, I want to
decide whether anything about that leaves my phone, and to see exactly what it is.

## Scope
**In:**
- The app records Dart errors on the phone (type + stack frames, never the message; ADR-0028).
- **Settings → Problem reports** (`settings-crashes`, `screen-crashes`): how many problems are stored, **See and
  send**, **Delete** (`btn-crashes-review`, `btn-crashes-delete`). "No problems recorded" when empty.
- **Preview** (`screen-crash-preview`): what it is for, an optional comment ("What were you doing?",
  `field-crash-comment`, at most 2 000 characters, as F-017), then the exact JSON including the comment (collapsed,
  "Show the exact data", as F-017), **Send** (`btn-crash-send`). Sent entries are removed; a failed send says so and keeps them.
- Worker: `POST /v1/crashes` (ADR-0028), format in `docs/engineering/crash-report-format.md`.

**Out:**
- Sending without the user's tap, or an "always send" setting (could follow if the owner wants it).
- Native crashes and ANRs (Android vitals, Xcode Organizer).
- Error messages, screenshots, logs, anything from the database.
- Telling the user about a problem anywhere else (no card, banner or notification; owner, 2026-12-16).

## UX
- Problems are only listed under **Settings → Problem reports** (owner, 2026-12-16); the row's subtitle says how
  many are stored ("2 problems recorded" / "No problems recorded").
- The preview says, in plain words: "This sends the kind of error and where in Kinlines' code it happened, the app
  version and your Android/iOS version. It never includes your people, notes or anything you typed, except the comment you write here." (en + el)
- Send → snackbar "Thanks, the report was sent"; failure → "Couldn't send. Try again later."

## Data
No database change: entries live in `crash_log.json` in the app's private support folder (ADR-0028). Not in
backups; erased by Delete all data. The comment is not stored: it lives on the preview until sent.

## Business rules
New, Approved (in `business-rules.md`):
- **BR-CRASH-01**: what is recorded and what never is (type + frames, app/OS version; never the message or user
  data).
- **BR-CRASH-02**: grouping by signature, count, first/last day; at most 20 entries, 90 days.
- **BR-CRASH-03**: nothing leaves the phone except when the user taps Send on the preview, which shows the exact
  data (same as BR-USAGE-03), including the optional comment (the user's own text, at most 2 000 characters);
  sent entries are removed.
- **BR-CRASH-04**: the log is not in backups and is erased by Delete all data.

## Acceptance criteria
- [ ] **AC1** — Given a Dart error, the log has one entry with its type and frames, and no message text.
  (BR-CRASH-01)
- [ ] **AC2** — The same error twice gives one entry with count 2; the 21st distinct error drops the oldest; entries
  older than 90 days are gone at start-up. (BR-CRASH-02)
- [ ] **AC3** — Nothing about problems appears outside Settings → Problem reports, whose row shows how many are
  stored (in its (i) dialog, like every Settings row's state, polish #16).
- [ ] **AC4** — See and send opens the preview; a typed comment appears in the exact JSON; Send posts it to `/v1/crashes`, signed; on
  success the entries are removed; on failure they stay and the user is told. (BR-CRASH-03)
- [ ] **AC5** — Settings → Problem reports shows the count, sends, and deletes. (BR-CRASH-03)
- [ ] **AC6** — Delete all data erases the log; a backup never contains it. (BR-CRASH-04)
- [ ] **AC7** — The Worker accepts a valid signed report, rejects bad format / signature / sizes, rate-limits, and
  deletes reports after 6 months (Vitest).
- [ ] **AC8** — The settings page and preview meet ADR-0013 in light/dark, en/el, 200 % text.

## Test plan
- Unit: frame cleaning (app frames kept, others reduced), signature, grouping, limits, JSON format.
- Widget: settings page, preview with comment (fake sender), Delete all data.
- Service: Vitest for `/v1/crashes`.
- Manual QA: `docs/qa/F-025.md`: a debug-only "Make a test crash" in the dev flavor, send from the A55, check D1.

## Decisions (owner, 2026-12-16)
1. Problems are listed only under Settings → Problem reports (no Reach out card).
2. The preview has an optional comment, as the usage report.
3. Limits on the phone: 20 entries, 90 days.

## Implementation notes
- Domain: `features/crashes/domain/crash_rules.dart` (frame cleaning, type, signature, grouping, limits, report
  JSON). SDK frames are reduced to the library (`dart:async`) like other packages: only Kinlines frames keep file,
  line and function.
- Data: `CrashLog` (the JSON file, written to a temp file then renamed) and `CrashRecorder` (never throws), hooked
  up in `bootstrap` through `FlutterError.onError`, `PlatformDispatcher.instance.onError` and `runZonedGuarded`
  before the database opens, so a failure to open it is recorded too. Pruning (90 days) at each start.
- The OS version comes from the existing `app.kinlines/device` channel (`osVersion`), Android and iOS.
- Sending: `UsageSender.send(body, kind: ReportKind.crashes)`; `HttpUsageSender` stays the only network class.
- The usage preview became the shared `ReportPreviewSheet` (components.md); the crash preview adds the comment.
- Dev builds: Settings → Developer → "Make a test crash" (`btn-dev-test-crash`) throws an uncaught `StateError`.
- Worker: `src/crashes.ts`, `migrations/0002_crash_reports.sql`, 5 reports per install per day (threat model T22,
  [crash-report-format](../../engineering/crash-report-format.md)). Needs the migration and a deploy before release
  (OWNER-GUIDE).
