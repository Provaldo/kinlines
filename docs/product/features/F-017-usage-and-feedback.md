# F-017 — Your usage and feedback

- **Status:** Done (approved 2026-12-06; phone checks passed 2026-12-07). **Change 7** (send to our own server):
  ADR-0024 accepted 2026-12-10; wording approved 2026-12-10; built 2026-12-13 (server live; AC22 phone check open).
- **Milestone:** M10
- **Personas:** P1, P3 (the friends in the test), the owner (product decisions)
- **Related:** ADR-0023, ADR-0024 (own endpoint), ADR-0019, ADR-0015 (settings), F-013 (backup / delete all),
  F-015 (share sheet), BR-USAGE-*, positioning.md (validation plan)

## Problem / user story
As the owner, I want to know how friends really use the app (do they still open it in week 3? which parts do they
use, which never?) and what they think of each part, so that I can decide what to build next. The app has no
internet and must never send anything by itself.
As a friend testing the app, I want to see exactly what is counted, and decide myself whether to share it, so that I
can help without giving up my privacy.

## Scope
**In:**
- **Counting on the phone, in every build, shown openly** (BR-USAGE-01/02). Only *how often* things happen, per day:
  never names, notes, dates, numbers or any other content.
  - **Days used**: the app was opened (came to the foreground) that day.
  - **Tabs**: each time Reach out, People, Upcoming or Settings is shown.
  - **Features**: from a fixed list, e.g. person added / imported, interaction logged, follow-up added /
    rescheduled, date added, fact added, gift idea added / given, quick action (call, SMS, WhatsApp, email), plan your
    week saved, card shared / scanned, backup made, tour part replayed, search used, a notification opened.
  - **Settings changed**: which setting was changed (language, reminders, weekly planning, app lock, contact goals,
    circles, phone region…), not its new value.
  - **Never used**: the features on the list with no count since counting started.
- **Settings → Your usage** (new screen): since when it counts; days used per week (week 1, 2, 3…); the tabs from most
  to least visited; the top features and settings; the "never used" list. A switch **Count my usage** (on by
  default) and **Reset**. A short line: "Counted only on this phone. Nothing is sent unless you share it."
- **Send feedback** (on the same screen): rate each main part (Reach out, People, a person's page, Upcoming, Plan your
  week, Gift ideas, Contact goals, My card) as **Useful / Not sure / Not useful / Haven't tried**, plus a free-text
  comment. **Preview** shows the exact text that will be shared; **Share** opens the share sheet (WhatsApp, email…).
  The summary also gives sizes: how many people, circles and open follow-ups (numbers only). It never contains names
  or content; only the comment is what the user typed themselves. The answers are forgotten after sharing.
- **What the wording must say** (owner, 2026-12-06), on the invitation card, at the top of Your usage and on the
  preview: (1) the numbers are **completely anonymous**: no names, no notes, nothing about the people in the app;
  (2) the user **sees exactly what gets sent** before it is sent, and nothing goes without their tap; (3) they are
  used **only to find out how to make the app more useful** for them; (4) the developer **would really appreciate
  their support** in this; (5) only **how many times** something happened is counted, never the thing itself: "the
  number of gift ideas you added, not the ideas themselves" (owner, 2026-12-06), so no one thinks their ideas or notes
  are collected. Warm and short, no pressure, no guilt (positioning: "no shame").
- **The 2-month invitation** (owner, 2026-12-06): 60 days after counting started, one card on Reach out. Draft copy:
  **"Help make the app better for you"** — "Would you share how you use the app and what you think? It's completely
  anonymous: no names, no notes, only numbers like 'opened 5 days this week'. You'll see exactly what gets sent
  before anything leaves your phone, and it's used only to make the app more useful. I'd really appreciate your
  help!"
  → **Review and share** (opens Your usage) · **Not now** (back in 30 days) · **Don't ask again**. A card only, no
  notification. Nothing is sent from the card.
- Turning counting off stops it but **keeps** the counts so far, still shown and shareable (BR-USAGE-04). Reset
  deletes them and starts again today.
- Usage counts are in backups, restored only when chosen (change 6); cleared by Delete all data (BR-USAGE-05).

**Out (later):**
- Sending anything without the user tapping Send, analytics services, crash reporting.
- Time spent per screen, taps, scrolls, or anything finer than "how many times per day".
- Counting while the onboarding tour runs (it uses sample data; tour replays are counted once as "tour part replayed").
- Themes (device-polish #22): built in F-026; the chosen appearance and colour theme are counted settings and go
  in the report as `prefs` (format 2).

## UX
- Settings: new tile **Your usage and feedback** ("Only on this phone") after Backup & data.
- Your usage screen, top to bottom:
  1. Intro line, the installed version ("App version 0.1.0 (1)", owner 2026-12-06), switch **Count my usage** +
     "Counting since 6 Dec 2026". The version is also the first line of the shared summary.
  2. **Days used**: one row per week since counting started ("Week 1 · 5 of 7 days"), newest first.
  3. **Most used**: tabs in order with counts; top 5 features; top 3 settings changed.
  4. **Not used yet**: the features with 0, in words.
  5. **Your feedback**: one row per part with 4 choice chips; a comment field.
  6. Buttons: **Preview and share** (primary) · **Reset counts** (text button, asks first).
  The intro (1) carries the four points of "What the wording must say", e.g. "Completely anonymous: only numbers,
  never names or notes. Nothing is sent unless you share it, and you see exactly what goes. It's used only to make
  the app more useful for you, and your help is really appreciated."
- Preview sheet: "This is exactly what will be sent. Completely anonymous." above the plain text, scrollable, then
  **Share** / **Cancel**. Example:
  ```
  Circles usage · app 1.0.0 (Greek) · since 6 Dec 2026 (63 days)
  Sizes: people 45 · circles 7 · open follow-ups 6
  Days used per week: W1 6 · W2 4 · W3 5 · …
  Tabs: Reach out 210 · People 95 · Upcoming 40 · Settings 12
  Top features: interaction logged 48 · follow-up added 20 · …
  Settings changed: language 2 · reminders 1
  Never used: gift ideas, card scanned, backup
  Feedback: Reach out useful · Upcoming not sure · Gift ideas haven't tried · …
  Comment: …
  ```
- The invitation card follows the Reach out card style (as the planning nudge, F-021).
- Empty state (counting just started or off): "Nothing counted yet." / "Counting is off."
- ADR-0013: TalkBack reads weeks and counts in full ("Week 1, 5 of 7 days"); choice chips say their state; Greek.

## Data
- New table `usage_counts`: `day` (local date, `YYYY-MM-DD`), `key` (text from the fixed list, e.g. `tab.people`,
  `interaction.log`, `setting.language`, `app.open`), `count` (int); primary key (`day`, `key`). Schema v17.
- New `AppSetting` keys: `usage_enabled` (absent = on), `usage_since` (local date counting started / was reset),
  `usage_invite` (`dismissed` | `never`; absent = not shown yet), `usage_invite_later` (date "Not now" was tapped).
- The feedback answers are not stored: they live on the screen until shared or left.
- Update `data-model.md` and `shared/db/schema.sql` with the build.

## Business rules (see business-rules.md)
BR-USAGE-01 … BR-USAGE-06.

## Acceptance criteria
- [x] **AC1** — Opening the app on 3 different days and visiting People twice shows "3 days" in its week and People
  with 2. (BR-USAGE-01/02)
- [x] **AC2** — Logging an interaction for Ann adds 1 to "interaction logged"; nothing stored or shown contains "Ann"
  or any other name, note or date. (BR-USAGE-01)
- [x] **AC3** — Changing the language adds 1 to "language" under settings changed, without the language picked.
- [x] ~~**AC4** — Features with no count since counting started are listed under Not used yet.~~ (removed by change 3)
- [x] **AC5** — Preview shows the whole text to be shared; Share opens the share sheet with exactly that text; the
  app has no INTERNET permission and sends nothing itself. (BR-USAGE-03)
- [x] **AC6** — Count my usage off → nothing more is counted, the counts so far stay and can still be shared; on again
  carries on from them. Reset asks, then deletes and restarts. (BR-USAGE-04)
- [x] **AC7** — Day 60 after `usage_since`: the invitation card shows on Reach out; Review opens Your usage; Not now
  and Don't ask again hide it as in BR-USAGE-06; it never shows while counting is off.
- [x] ~~**AC8** — A backup doesn't contain usage counts or usage settings~~ (replaced by AC16, change 6); Delete all
  data clears them. (BR-USAGE-05)
- [x] **AC9** — The tour's sample pages count nothing. Migration v16 → v17 keeps all data.
- [x] **AC10** — ADR-0013: TalkBack, 200% text, light / dark, Greek.
- [x] **AC11** — The invitation card, the top of Your usage and the preview each say: nothing about the people in
  your app (change 2: not "completely anonymous"; an email shows the sender), you see
  exactly what is sent, used only to make the app more useful, the developer would appreciate the help, and only
  counts are kept, never the items (en, el).

## Test plan
- Unit (clock pinned): the key list, week grouping, most used / never used, the share text (no names: generated from
  counts only), invitation timing.
- Drift: repository increments (one row per day and key), reset, off; v16 → v17 migration test; backup excludes the
  table.
- Widget: one test per AC with fakes; a11y light / dark; 200% text.
- Manual QA: `docs/qa/F-017.md` (A55: share to WhatsApp and email).

## Decisions (owner, 2026-12-06)
- Usage reaches the owner only when the user taps Share; counting is in every build, shown openly in Settings.
- Counted: days used, tabs (most visited), features, settings changed (most changed), never used.
- Feedback: a form in Settings (per-part rating + comment), shared with the summary.
- Invitation after 2 months of use; **Not now** shows the card again 30 days later; card only, no notification.
- Friends test: the owner asks the friends to share from Settings → Your usage at week 3.
- The summary includes sizes: numbers of people, circles and open follow-ups (numbers only).
- Feedback answers are forgotten after sharing.
- Turning counting off keeps the counts so far; only Reset deletes them.

## Open questions
- None.

## Implementation notes (part 1)
- Domain `features/usage/domain`: `UsageKey` (the fixed list, BR-USAGE-01; stored keys never change), `weeksUsed`,
  `mostUsed`, `neverUsed`. Data: `DriftUsageRepository` (one upsert per count, only while on). The tour's sandbox
  has its own database, so sample pages count there, not in the user's data (AC9).
- Counted from: `UsageListener` around the home shell (app to the foreground, tab changes, opening a profile,
  timeline, Plan your week, my card(s), Backup & data, Share a person); controllers for actions and settings
  (`ref.countUsage(...)`, never throws or waits).
- The features list as built: people added / imported, profiles and timelines opened, contacts logged, reconnects
  added / done, dates, facts, important people, gift ideas added / given, contact details saved, calls and messages
  from the app, personal goals set, Plan your week opened / weeks planned, my card opened, cards received, people
  shared, Backup & data opened, tour replayed, swipe between tabs (F-024). Settings: language, phone region, reminders, weekly planning, circles,
  contact goals, Upcoming view. (Search and notifications opened are not counted: no single place to hook them
  without counting keystrokes.)
- The version comes from the platform (`app.kinlines/device` channel, `appVersion`: Android `PackageManager`, iOS
  `CFBundleShortVersionString` + `CFBundleVersion`), so no package is added.

## Implementation notes (part 2)
- Feedback answers live only in the screen's state: gone after sharing or leaving the page.
- The summary (`usageSummaryText`) is built from the counts, the sizes (people not archived, circles that are on,
  open reconnects), the version, the app language code and the user's answers; it's shown in full in the preview
  and shared as plain text (`Sharer.shareText`, share sheet). It is in the app's language. After a share, the
  invitation never shows again (BR-USAGE-06).
- Invitation: `showUsageInvite` (domain), a card at the top of Reach out (also when Reach out is otherwise empty).

## Change 1 (owner, 2026-12-06): send by email to the developer (replaced by change 7)
- The preview's main button is **Send by email**: it opens the user's email app with the summary filled in, addressed
  to **provaldo.code@gmail.com** (`developerEmail`), subject "Usage and feedback · app 0.1.0 (1)". The user taps Send
  in their email app. **Share another way** keeps the share sheet. No email app: the share sheet opens instead.
- The owner asked for the email to go **automatically**. That would need the INTERNET permission and a server or
  mail service, which ADR-0019 and BR-USAGE-03 rule out ("nothing leaves unless the user shares it"), so the email
  is prepared, not sent, by the app. Changing that needs a new ADR.
- The preview says so: "Send by email opens your email app with everything filled in, addressed to
  provaldo.code@gmail.com. Nothing is sent until you tap Send there." Uses `mailto:` (already declared for quick
  actions, ADR-0017): no new permission or package.

## Change 2 (owner, 2026-12-06): a structured report
- What is sent is a **JSON report** (format 1, [usage-report-format.md](../../engineering/usage-report-format.md))
  between BEGIN / END marker lines, with the fixed subject **`[Circles usage] v1`** (English, never changes), so mail
  rules can pick reports out and a script can collect them. Keys are stable and in English; counts are **per week**;
  only what was used is listed (no zeros: "never used" follows from the fixed key list).
- A **random report id** per install (`usage_report_id`, linked to nothing, device-only) to drop duplicates and follow
  one install over weeks.
- The preview keeps the readable summary (app language) and adds **Show the exact data**: the JSON that is sent.
- Wording: an email shows the sender's address, so the screens no longer say "completely anonymous". They say
  "nothing about the people in your app: only numbers, never names or notes", and the intro and preview add "if
  you send it by email, your address shows as the sender".
- The Gmail → sheet processing is not built yet (owner: later).

## Change 3 (owner, phone check 2026-12-06): a calmer page
- **No "Not used yet"** on the page or in the readable summary (the report never had it; a reader can still work it
  out from the fixed key list).
- **Big sections start closed**, with a one-line summary: Days used ("Week 3 · 5 of 7 days"), Tabs, Most used and
  Settings changed ("Most often: People"). Tap to open.
- **Feedback in a sheet:** the page shows one line and **Send feedback**. The sheet has a row per part; **every part
  needs an answer** (see change 4). The comment is folded under "Anything else? (optional)". Closing the sheet keeps
  the answers until they are sent or the page is left.
- **Thank-you dialog:** after sending, "Thank you!" stays until **Close** (it used to be a snackbar that vanished).
- [x] **AC12** — Your usage opens with the sections closed and their summaries; no "Not used yet".
- [x] **AC13** — Send feedback: Preview goes on only once all 8 parts have an answer (change 4); the comment is optional.
- [x] **AC14** — After sending, the thank-you dialog stays until Close; the next feedback starts empty.

## Change 4 (owner, phone check 2026-12-07): a feedback sheet that guides
- **Parts say what they are:** Reach out tab, People tab, Contact details screen, Upcoming tab, Plan your week feature,
  Gift ideas feature, Contact goals feature, My card export feature (Greek: Καρτέλα «Επανασύνδεση», … Λειτουργία
  εξαγωγής «Η κάρτα μου»). The same names are used in the readable summary.
- **Required, and said so:** each title ends with `*`; the top line asks "Which parts and features of the app did you
  find useful? (Sections with an * are required.)".
- **Each part opens and closes:** unanswered parts start open; picking an answer closes the part, shows the answer
  under its title and a **green tick** (`status.onTrack`). Tapping the title reopens it.
- **Preview is always enabled.** Tapped with parts missing: a warning above the button ("Please answer all the
  required sections first. The ones still missing are marked with !") and the missing parts get an **amber "!"**
  (`status.dueSoon`); nothing scrolls or opens (change 5). Answering one turns its "!" into the tick. Screen readers
  hear each title as "…, required, answered: Useful" / "not answered yet" / "still needs an answer"; the warning is a
  live region.
- [x] **AC15** — Preview with nothing answered: the warning and "!" on every part, nothing moves; answering Reach
  out closes it with a tick and "Useful" under the title; reopening and tapping the same answer clears it.

## Change 5 (owner, phone check 2026-12-07)
- **Smooth opening and closing:** a part's answers slide open and closed, the arrow turns and the tick / "!" fade in
  (`AppDurations.medium`); with the phone's "Remove animations" on, it changes at once.
- **No jump to the missing parts:** tapping Preview with parts missing only shows the warning and the "!" marks, so the
  user can read why; it no longer scrolls up.

## Change 6 (owner, phone check 2026-12-07): usage numbers in backups
- A backup now holds the usage counts and usage settings (counting on/off, the start day, the invitation's state).
  The random report id stays on the phone.
- After Merge or Replace, the restore question (F-013 change 2) has a **Usage numbers** checkbox, unticked, shown
  only when the backup has usage numbers (older backups don't).
- Ticked: the backup's numbers **replace** this phone's, on Merge too. Counts are never added up: restoring a
  phone's own backup would double them. Unticked: this phone's numbers stay as they are.
- [x] **AC16** — Phone A with "People 3 times" backs up; phone B with "Contacts logged 1" restores with Usage numbers
  ticked → B shows A's numbers and A's start day, and no "Contacts logged". Unticked → B keeps its own.
- [x] **AC17** — An older backup without usage numbers: the checkbox isn't shown.
- ADR-0023 amendment; BR-BACKUP-05, BR-USAGE-05.

## Change 7 (owner, 2026-12-10): sent by the app to our own server
Why: an emailed report can be edited, the mailbox accepts anything, and the user leaves the app. Decided in
ADR-0024 after the [threat model](../../engineering/usage-api-threat-model.md).
- The preview's main button is **Send**. The app sends the report itself over HTTPS to the Kinlines usage server,
  only after that tap; nothing is ever sent in the background or retried by itself (BR-USAGE-03).
- **Send by email** and **Share another way** are removed, and so is the email address on the screens.
- While sending: the button shows progress and can't be tapped twice. Sent: the thank-you dialog (change 3), the
  answers are cleared, the invitation never shows again (BR-USAGE-06). Not sent (no internet, server busy or
  refused): a message, the answers stay, the user can tap Send again later.
- Each install signs its reports with its own key, made in the phone's secure hardware and never shown or backed up
  (ADR-0024). Delete all data deletes it; the next report starts a new install.
- The report itself is unchanged (format 1, [usage-report-format](../../engineering/usage-report-format.md));
  **Show the exact data** still shows it, including the report id.
- The comment is limited to 2 000 characters.
- **Wording (approved by the owner 2026-12-10; Greek to match):**
  - Intro: "Nothing about the people in your app: only numbers, never names or notes. Nothing is sent unless you
    tap Send, and you see exactly what goes. It's used only to make the app more useful for you, and your help is
    really appreciated." (drops the email sentence)
  - Preview note: "Nothing about the people in your app: only numbers and your own answers. Tapping Send sends
    this to the developer over a secure connection. Nothing else leaves your phone."
  - Comment hint: "What would make the app better for you? Please don't write names or private details."
  - Not sent: "Couldn't send it. Check your internet connection and try again later. Your answers are kept."
- [x] **AC18** — Preview → Send: one request to the usage server with exactly the data under "Show the exact data";
  the thank-you dialog; nothing else is sent, before or after. (BR-USAGE-03)
- [x] **AC19** — No internet (or the server refuses): the "Couldn't send" message, the answers stay, nothing is
  retried by itself; Send again works once online.
- [x] **AC20** — The preview has no email or share options and no email address.
- [x] **AC21** — A report with a changed number or someone else's report id is refused by the server (signature,
  first-use key; server tests).
- [ ] **AC22** — Release build on a real phone with a per-app traffic monitor: while scanning a card, using the app
  and sending a report, the only connection is to the usage server (ADR-0024, T15).
- [x] **AC23** — A comment with hidden characters (bidi controls, zero-width spaces) is stored cleaned; one that
  looks like code or instructions to an AI is stored and flagged; the user sees the normal thank-you either way
  (server tests; threat model T19, T21).

