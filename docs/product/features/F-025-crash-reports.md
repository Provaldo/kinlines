# F-025 — Crash reports

- **Status:** Draft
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
- After a recorded error, the next time the app opens: a card on Reach out, "Kinlines ran into a problem" with
  **See and send** · **Not now** (`card-crash`, `btn-crash-review`, `btn-crash-dismiss`).
- **Settings → Problem reports** (`settings-crashes`, `screen-crashes`): how many problems are stored, **See and
  send**, **Delete** (`btn-crashes-review`, `btn-crashes-delete`). "No problems recorded" when empty.
- **Preview** (`screen-crash-preview`): what it is for, then the exact JSON (collapsed, "Show the exact data", as
  F-017), **Send** (`btn-crash-send`). Sent entries are removed; a failed send says so and keeps them.
- Worker: `POST /v1/crashes` (ADR-0028), format in `docs/engineering/crash-report-format.md`.

**Out:**
- Sending without the user's tap, or an "always send" setting (could follow if the owner wants it).
- Native crashes and ANRs (Android vitals, Xcode Organizer).
- Error messages, screenshots, logs, anything from the database.
- A comment field (the usage report has one; crash reports could get one later).

## UX
- The card appears on Reach out above the list, once per new problem; **Not now** hides it until another problem
  is recorded. It never appears during the tour or while the lock is shown.
- The preview says, in plain words: "This sends the kind of error and where in Kinlines' code it happened, the app
  version and your Android/iOS version. It never includes your people, notes or anything you typed." (en + el)
- Send → snackbar "Thanks, the report was sent"; failure → "Couldn't send. Try again later."

## Data
No database change: entries live in `crash_log.json` in the app's private support folder (ADR-0028). Not in
backups; erased by Delete all data. The "card dismissed" marker is in the same file.

## Business rules
New, Draft (in `business-rules.md` once approved):
- **BR-CRASH-01**: what is recorded and what never is (type + frames, app/OS version; never the message or user
  data).
- **BR-CRASH-02**: grouping by signature, count, first/last day; at most 20 entries, 90 days.
- **BR-CRASH-03**: nothing leaves the phone except when the user taps Send on the preview, which shows the exact
  data (same as BR-USAGE-03); sent entries are removed.
- **BR-CRASH-04**: the log is not in backups and is erased by Delete all data.

## Acceptance criteria
- [ ] **AC1** — Given a Dart error, the log has one entry with its type and frames, and no message text.
  (BR-CRASH-01)
- [ ] **AC2** — The same error twice gives one entry with count 2; the 21st distinct error drops the oldest; entries
  older than 90 days are gone at start-up. (BR-CRASH-02)
- [ ] **AC3** — After a recorded error, the Reach out card shows once; Not now hides it until a new error.
- [ ] **AC4** — See and send opens the preview with the exact JSON; Send posts it to `/v1/crashes`, signed; on
  success the entries are removed; on failure they stay and the user is told. (BR-CRASH-03)
- [ ] **AC5** — Settings → Problem reports shows the count, sends, and deletes. (BR-CRASH-03)
- [ ] **AC6** — Delete all data erases the log; a backup never contains it. (BR-CRASH-04)
- [ ] **AC7** — The Worker accepts a valid signed report, rejects bad format / signature / sizes, rate-limits, and
  deletes reports after 6 months (Vitest).
- [ ] **AC8** — Card, settings page and preview meet ADR-0013 in light/dark, en/el, 200 % text.

## Test plan
- Unit: frame cleaning (app frames kept, others reduced), signature, grouping, limits, JSON format.
- Widget: card, settings page, preview (fake sender), Delete all data.
- Service: Vitest for `/v1/crashes`.
- Manual QA: `docs/qa/F-025.md`: a debug-only "Make a test crash" in the dev flavor, send from the A55, check D1.

## Open questions
1. **How the user hears about it:** the Reach out card on next start (proposed), or only Settings → Problem
   reports?
2. **An optional comment** ("what were you doing?") on the preview, as in the usage report?
3. **Retention on the phone:** 20 entries / 90 days OK?
