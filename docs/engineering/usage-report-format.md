# Usage report format (F-017)

What a user sends from Settings → Your usage (ADR-0023, BR-USAGE-03). Framework-agnostic: any app version or
port must produce exactly this. The Flutter builder is `features/usage/domain/usage_report.dart`, with a contract
test (`test/features/usage/domain/usage_report_test.dart`).

## The message
- **Subject** (email): always `[Circles usage] v1` — English, whatever the app language, so a mail rule can pick
  reports out. `v1` is the format version below.
- **Body**: the JSON between two marker lines, nothing else:
  ```
  ----- BEGIN CIRCLES USAGE -----
  { ...JSON... }
  ----- END CIRCLES USAGE -----
  ```
  The same body goes through "Share another way" (WhatsApp, etc.), so a script can find a report in any message.
- Sent by email to `provaldo.code@gmail.com` (the user's email app, `mailto:`); the user taps Send there.

## JSON, format 1
| Field | Type | Meaning |
|---|---|---|
| `format` | int | `1`. Bumped with any change to this table. |
| `report` | string | Random UUID made once per install, linked to nothing (`usage_report_id`): drop duplicates, follow one install over weeks. Cleared by Delete all data. |
| `app` | string \| null | Installed version, e.g. `0.1.0 (1)`. |
| `platform` | string | `android` or `ios`. |
| `lang` | string | App language code (`en`, `el`). |
| `since` | string \| null | Local day counting started or was reset, `YYYY-MM-DD`. |
| `until` | string | Local day the report was made. |
| `sizes` | object | `people` (not archived), `circles` (on), `openReconnects`: numbers only. |
| `weeks` | array | One object per week from `since`, oldest first: `w` (1…), `days` (days the app was opened), `of` (days in that week so far, ≤ 7), `counts` (key → count, only keys used that week; tabs and features, no settings). |
| `settings` | object | Setting key → times changed over the whole period (never the value). Only settings changed. |
| `feedback` | object | Part → rating. Since F-017 change 3 every part is answered; readers still accept missing parts (older apps sent only those answered). Parts: `reachOut`, `people`, `person`, `upcoming`, `weeklyPlan`, `giftIdeas`, `contactGoals`, `myCard`. Ratings: `useful`, `notSure`, `notUseful`, `notTried`. |
| `comment` | string | The user's own words; left out when empty. |

Keys in `counts` / `settings` are the stored usage keys (`UsageKey.key`, BR-USAGE-01), e.g. `tab.people`,
`interaction.log`, `gift_idea.add`, `setting.language`. Absent = 0: "never used" is every feature key of the
fixed list that no week contains. Keys are never renamed; new ones may appear in newer app versions (readers
ignore keys they don't know).

## Example
```json
{
  "format": 1,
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
  "comment": "More reminders please"
}
```

## Processing (later)
A Gmail filter on the subject plus a script that parses the JSON between the markers into a sheet (one row per
report, one row per report × week × key) is planned but not built yet (owner, 2026-12-06).
