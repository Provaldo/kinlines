# Crash report format (F-025)

What a user sends from Settings → Problem reports (ADR-0028, BR-CRASH-*). Framework-agnostic: any app version or
port must produce exactly this. The Flutter builder is `features/crashes/domain/crash_rules.dart`
(`crashReportJson`, `cleanFrames`, `cleanType`), tested in `test/features/crashes/domain/crash_rules_test.dart`;
the server's validation is `services/usage-api/src/crashes.ts`.

## How it is sent
Exactly as a usage report ([usage-report-format](usage-report-format.md), "How it is sent"): same server, same
headers, same install key and signature, same 16 KB limit, same answers. Only the path differs:
`POST https://<usage server>/v1/crashes`. Differences:
- Each send is stored as a new row (no replace).
- At most 5 crash reports per install per UTC day (`429 rate_limited` after that), and 1 000 across all installs.
- On `201` the app removes the entries it sent; on anything else it keeps them and says "Couldn't send".

## What the phone keeps (the log)
A JSON file `crash_log.json` in the app's private support folder (not the database, not in backups, erased by
Delete all data): `{"version": 1, "entries": [...]}`, each entry the fields of a problem below plus `signature`
(type + the top 5 Kinlines frames, joined with `|`). At most 20 entries (the one seen longest ago goes first);
entries not seen for 90 days are dropped at start-up (BR-CRASH-02).

## JSON, format 1
| Field | Type | Meaning |
|---|---|---|
| `format` | int | `1`. Bumped with any change to this table. |
| `report` | string | The install's usage report id (UUID), as in usage reports. |
| `app` | string \| null | Installed version when sent, e.g. `0.1.0 (1)`. |
| `flavor` | string | `prod` or `dev`. |
| `platform` | string | `android` or `ios`. |
| `os` | string \| null | `Android <release> (API <n>)` or `iOS <version>`. No model, no build id. |
| `sent` | string | Local day of sending, `YYYY-MM-DD`. |
| `problems` | array | 1–20 problems, as stored on the phone. |
| `problems[].type` | string | The error's runtime type (`StateError`), or `?` when it isn't a plain type name. **Never the message.** |
| `problems[].count` | int | Times it happened (≥ 1). |
| `problems[].first`, `.last` | string | Local days first and last seen; `first ≤ last ≤ sent`. |
| `problems[].app` | string \| null | App version when it last happened. |
| `problems[].frames` | array | ≤ 30 cleaned stack frames, top first (below). |
| `comment` | string | The user's own words, ≤ 2 000 characters; left out when empty. |

### Frames (BR-CRASH-01)
- Kinlines code: `kinlines/<path>.dart:<line> <function>`, e.g. `kinlines/features/dates/domain/important_date.dart:32 StoredDate.parse`.
  Function names use only `A–Z a–z 0–9 _ . < > $` and space (so `<anonymous closure>` passes).
- Another package: only `package:<name>`; the SDK: only `dart:<library>`. Repeats of the same one in a row are folded.
- Anything else (native frames, paths on the phone, lines that don't parse): `?`.
- `<asynchronous suspension>` lines are dropped.

Builds are not obfuscated, so these frames are readable as they are: open the file and line on GitHub at the tag of
the problem's `app` version.

## Example
```json
{
  "format": 1,
  "report": "3f6d2c1e-8a4b-4f0e-9a51-2b7d8c9e0f12",
  "app": "0.1.0 (1)",
  "flavor": "prod",
  "platform": "android",
  "os": "Android 16 (API 36)",
  "sent": "2026-12-16",
  "problems": [
    {
      "type": "StateError",
      "count": 2,
      "first": "2026-12-10",
      "last": "2026-12-12",
      "app": "0.1.0 (1)",
      "frames": [
        "kinlines/features/dates/domain/important_date.dart:32 StoredDate.parse",
        "kinlines/features/dates/data/drift_dates_repository.dart:104 DriftDatesRepository.toDomain",
        "dart:_internal",
        "dart:async",
        "package:flutter",
        "?"
      ]
    }
  ],
  "comment": "I was adding a birthday"
}
```

## Validation and storage (the server)
Refuse, never repair (threat model T22): unknown or missing fields, a type or frame outside the shapes above, an
`os` not starting with `Android ` / `iOS `, impossible days, `sent` more than a day ahead of UTC, more than 20
problems or 30 frames, a count outside 1–10 000, a comment over 2 000 characters → `400 invalid`. The comment is
cleaned and flagged as in usage reports (T19). Stored in D1 `crash_reports` (`migrations/0002_crash_reports.sql`):
the validated JSON, its flags, when it arrived; no IP. Deleted after 6 months.
