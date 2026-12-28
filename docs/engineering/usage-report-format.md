# Usage report format (F-017)

What a user sends from Settings → Your usage (ADR-0023, ADR-0024, BR-USAGE-03). Framework-agnostic: any app version or
port must produce exactly this. The Flutter builder is `features/usage/domain/usage_report.dart`, with a contract
test (`test/features/usage/domain/usage_report_test.dart`).

## How it is sent (ADR-0024, F-017 change 7)
- **Request:** `POST https://<usage server>/v1/reports` over HTTPS only, after the user taps Send.
  - Body: the JSON below, UTF-8, exactly the bytes shown under "Show the exact data". At most 16 KB.
  - `Content-Type: application/json`
  - `X-Kinlines-Key`: this install's public key, ECDSA P-256, SubjectPublicKeyInfo DER, base64 (standard
    alphabet, `=` padding).
  - `X-Kinlines-Signature`: ECDSA P-256 with SHA-256 over the exact body bytes, DER-encoded, base64.
- **Key:** made once per install in secure hardware (Android Keystore, iOS Secure Enclave), never exported or
  backed up; Delete all data deletes it. The server stores the public key with the first report of a `report` id
  (trust on first use) and refuses later reports for that id signed by another key.
- **Answer:** the app reads the status code only, follows no redirects.
  | Status | Body `code` | Meaning | App shows |
  |---|---|---|---|
  | 201 | — | Stored (or replaced the same `report` + `until`) | Thank you |
  | 400 | `invalid` | Not format 1 or 2, a field out of range, unknown top-level field | Couldn't send |
  | 401 | `bad_signature` | Signature doesn't match the body, or the key isn't the one registered for this id | Couldn't send |
  | 413 | `too_large` | Body over 16 KB | Couldn't send |
  | 429 | `rate_limited` | Too many reports from this connection, or the daily cap is reached | Couldn't send |
  | other / no answer | — | Server or network down | Couldn't send |
- Email (`[Circles usage] v1` subject, BEGIN / END marker lines) was the transport before change 7; readers of old
  emailed reports can still find the JSON between the markers.

## JSON, format 2 (F-026; format 1 is the same without `prefs`)
| Field | Type | Meaning |
|---|---|---|
| `format` | int | `2` (format 1 from apps before F-026: no `prefs`). Bumped with any change to this table. |
| `report` | string | Random UUID made once per install, linked to nothing (`usage_report_id`): drop duplicates, follow one install over weeks. Cleared by Delete all data. |
| `app` | string \| null | Installed version, e.g. `0.1.0 (1)`. |
| `platform` | string | `android` or `ios`. |
| `lang` | string | App language code (`en`, `el`). |
| `since` | string \| null | Local day counting started or was reset, `YYYY-MM-DD`. |
| `until` | string | Local day the report was made. |
| `sizes` | object | `people` (not archived), `circles` (on), `openReconnects`: numbers only. |
| `weeks` | array | One object per week from `since`, oldest first: `w` (1…), `days` (days the app was opened), `of` (days in that week so far, ≤ 7), `counts` (key → count, only keys used that week; tabs and features, no settings). |
| `settings` | object | Setting key → times changed over the whole period (never the value). Only settings changed. |
| `prefs` | object | Format 2 only, required: `appearance` (`system`, `light`, `dark`) and `colors` (the colour theme's id, e.g. `periwinkle`, `sand`), as chosen when the report was made (F-026, BR-THEME-03). `system` is sent as is: never the phone's own setting. |
| `feedback` | object | Part → rating. Since F-017 change 3 every part is answered; readers still accept missing parts (older apps sent only those answered). Parts: `reachOut`, `people`, `person`, `upcoming`, `weeklyPlan`, `giftIdeas`, `contactGoals`, `myCard`. Ratings: `useful`, `notSure`, `notUseful`, `notTried`. |
| `comment` | string | The user's own words; left out when empty. |

Keys in `counts` / `settings` are the stored usage keys (`UsageKey.key`, BR-USAGE-01), e.g. `tab.people`,
`interaction.log`, `gift_idea.add`, `setting.language`. Absent = 0: "never used" is every feature key of the
fixed list that no week contains. Keys are never renamed; new ones may appear in newer app versions (readers
ignore keys they don't know).

## Example
```json
{
  "format": 2,
  "report": "3f6d2c1e-8a4b-4f0e-9a51-2b7d8c9e0f12",
  "app": "0.1.0 (1)",
  "platform": "android",
  "lang": "el",
  "since": "2026-12-07",
  "until": "2026-12-16",
  "sizes": { "people": 45, "circles": 7, "openReconnects": 6 },
  "weeks": [
    { "w": 1, "days": 6, "of": 7, "counts": { "tab.people": 12, "interaction.log": 4 } },
    { "w": 2, "days": 2, "of": 3, "counts": { "tab.people": 3 } }
  ],
  "settings": { "setting.language": 1 },
  "feedback": { "reachOut": "useful", "giftIdeas": "notTried" },
  "prefs": { "appearance": "system", "colors": "sand" },
  "comment": "More reminders please"
}
```

## Validation and storage (the server)
Format 1 or 2 (`prefs` required in 2 and refused in 1; `appearance` from the list, `colors` a lowercase word of at most 20 letters, no other field: a new theme needs no server release); `report` a UUID; `since` / `until` real dates, `since` ≤ `until`; `weeks` in order with
`0 ≤ days ≤ of ≤ 7`; keys match `^[a-z_]+(\.[a-z_]+)*$`; counts are whole numbers from 0 to 10 000; ratings and
parts from the lists above; `comment` at most 2 000 characters. Anything else is refused, never repaired. Stored
as received, one row per (`report`, `until`), without the IP; each row is deleted 6 months after it arrived.
Totals without the report id are kept (threat model Q4).

The comment is the only free text (threat model T19, T21):
- Cleaned, not refused: Unicode NFC; control characters removed except line breaks; bidi controls
  (U+202A–U+202E, U+2066–U+2069) and zero-width spaces removed (the zero-width joiner stays); then the 2 000 limit.
- Flagged, not refused: a `flags` column lists `markup`, `formula`, `script` or `prompt` when the comment looks like
  one. The sender gets 201 either way.
- The `400 invalid` answer's body is `{"code":"invalid","message":"Please don't do that. You know what you did. :)"}`.
  The app never sends an invalid report, so users never see it.

## Processing
An insights tool on the owner's computer ([Provaldo/kinlines-insights](https://github.com/Provaldo/kinlines-insights),
threat model Q5; it follows this format and never changes it) reads the stored reports and writes a report: weeks still active, use
per feature, never used, ratings per part and how they change, all comments (flagged ones marked). Cells
starting with `= + - @`, tab or CR are escaped; HTML output escapes the text (threat model T19). If an AI
summarises comments, it follows T21: quoted data, no tools or accounts, the owner reads the result.
