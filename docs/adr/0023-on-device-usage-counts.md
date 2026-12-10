# ADR-0023 — On-device usage counts, shared only by the user

- **Status:** Accepted
- **Date:** 2026-12-06
- **Deciders:** Owner (F-017 decisions 2026-12-06)
- **Scope:** Product + Flutter

## Context
The validation plan (positioning.md) asks whether friends still use the app in week 3, and which parts they use.
The app has no account, no cloud and no INTERNET permission (ADR-0019), and the product promise is "remember,
don't track" and "privacy you can verify". Any usage measurement must fit inside that promise.

## Options considered
1. **Analytics SDK (Firebase, PostHog…)**: needs INTERNET, sends data by itself, adds a third party. Breaks ADR-0019
   and the positioning. Rejected.
2. **Ask friends in interviews only**: no numbers; people misremember how often they used something. Kept as a
   complement, not enough on its own.
3. **Daily counters in the app's own encrypted database, shown in Settings, shared only through the share sheet
   when the user taps Share**: no network, the user sees every number and the exact text before it leaves, and can
   switch it off or reset it. Only "how many times per day" for a fixed list of keys; never content.

## Decision
We choose **option 3**. A `usage_counts` table (`day`, `key`, `count`) in the existing encrypted database; keys come
from a fixed list in the domain layer, so nothing free-form (and so no personal data) can be stored. Counting is on
by default in every build and shown openly in Settings → Your usage, with an off switch (which stops counting and
keeps the counts so far) and Reset (which deletes them). Sharing is a plain-text summary through the existing share
sheet (`share_plus`, ADR-0019): no new package, no new permission.

## Consequences
- Positive: real week-1-vs-week-3 numbers for the friends test; consistent with "no internet"; easy to audit (one
  table, one list of keys, one text builder with tests that it contains no names).
- Negative / trade-offs: data arrives only when a user chooses to share; small write on each counted event (one
  upsert, batched per day and key).
- Sending (F-017 change 1): the preview opens the user's email app (`mailto:`) addressed to the developer
  (provaldo.code@gmail.com) with the report filled in, or the share sheet. The app itself never sends. The report
  is versioned JSON with a fixed subject (`docs/engineering/usage-report-format.md`), so it can be processed by a
  mail rule and a script.
- Follow-ups: counts are device data, excluded from backups (BR-BACKUP-05 grows) and cleared by Delete all data;
  privacy policy (M9) describes this screen.

## Amendment (owner, 2026-12-07): usage numbers travel in the backup
A new phone started the usage page from zero, so a friend who moved phones looked like a new user. Backups now
include `usage_counts` and the usage settings (not `usage_report_id`, which stays per install). They are restored
only when the user ticks **Usage numbers** in the restore question, and then replace this phone's, on Merge too:
adding counts up would double them when a phone restores its own backup. The backup stays encrypted with the
user's password and leaves the phone only when the user saves or shares it (BR-BACKUP-01), so the promise of this
ADR holds. Rules: BR-BACKUP-05, BR-USAGE-05. The "excluded from backups" follow-up above no longer applies.

## Amendment (2026-12-10): ADR-0024
Reports no longer go through email or the share sheet: the app sends them to our own endpoint when the user taps
Send (ADR-0024). Counting, the fixed key list and "nothing leaves without the user's tap" are unchanged.
