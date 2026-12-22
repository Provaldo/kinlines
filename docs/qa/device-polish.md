# Phone polish pass

A dedicated walk through the whole app on the owner's phone (Samsung A55, Android 17, Greek, 3-button navigation),
to catch what tests and the emulator don't: wording, spacing, grouping, long lists, real contacts, other apps.
Scheduled in M10 after the F-016 merge and before F-017. Every finding gets a row; fixes reference the row.

## How
1. Install the dev build; use the app for real for a few days (real contacts, a couple of chats a day).
2. Walk every tab and every settings page in Greek, then once in English, once at 200% text, once with TalkBack.
3. For each screen note: wording (unclear, too long, wrong tone, untranslated), spacing (cramped, uneven, cut off),
   grouping (too many items, should be a collapsible section, wrong order), anything that feels slow or surprising.
4. Report findings to Claude in batches (a screenshot helps); they are logged below, fixed in small PRs, and checked
   again on the phone.

## Findings
| # | Date | Screen | Finding | Kind | Status |
|---|---|---|---|---|---|
| 1 | 2026-12-01 | People search | "αλεξανδρος" didn't find "'Αλέξανδρος" | bug | Fixed (ISSUE-012) |
| 2 | 2026-12-01 | Quick actions | Viber asked "Log this?" only the first time | bug | Fixed (ISSUE-011) |
| 3 | 2026-12-01 | Log sheet | Swiping down closed it without asking | UX | Fixed: still swipes, but asks "Discard changes?" first when something was entered (`showGuardedSheet`) |
| 9 | 2026-12-01 | Follow-up and other editor sheets | Swipe closed them without asking | UX | Fixed: same as the log sheet (`UnsavedChangesGuard`) |
| 8 | 2026-12-01 | Goals + circle reminders sheets | Save under the navigation buttons | layout | Fixed (`sheetInsets`) |
| 4 | 2026-12-01 | All editor sheets | Save under the navigation buttons | layout | Fixed (ISSUE-014) |
| 5 | 2026-12-01 | Reach out | "Plan your week" scrolled away with a long list | UX | Fixed: pinned above the list |
| 6 | 2026-12-01 | Lock screen | Reminder text with a name before unlocking | privacy | Fixed (ISSUE-013): no names |
| 7 | 2026-12-01 | Various | Wording, spacing, sections that should collapse (owner, details to collect) | polish | Split into rows 10+ |
| 10 | 2026-12-03 | Everywhere (Greek) | "Εκκρεμότητα" sounds formal, like a task; wanted a warm word about wanting to reconnect ("Επανασύνδεση"), maybe also as the Reach out tab name | wording | Fixed: Επανασύνδεση (EL tab + items); EN item "Reconnect", tab stays "Reach out" |
| 11 | 2026-12-03 | Reach out, Upcoming, profile | "Καθυστερεί · N μέρες" sounds like blame; prefer "Σε αναμονή" (it's fine not to do it at once: find a good moment, not a deadline) | wording | Fixed: "Σε αναμονή" / "Waiting" |
| 12 | 2026-12-03 | Follow-ups | No quick way to move an overdue follow-up: add "Reschedule" to a later day / time | feature | Fixed: Reschedule (Tomorrow · This weekend · Next week · Pick a day + time) on the profile, Reach out and Upcoming (BR-FU-06) |
| 13 | 2026-12-03 | Reach out | Feels crowded: more space between cards and sections | layout | Fixed: more space between cards, reasons and sections |
| 14 | 2026-12-03 | Reach out cards | "More" is a text button, "Log" a filled one: make both text buttons | layout | Fixed: Log is a text button like More |
| 15 | 2026-12-03 | App shell | Switch tabs by swiping left / right too, not only the bottom bar | feature | Fixed: F-024 (page follows the finger, tab main pages only; switches on release, swipes chain) |
| 16 | 2026-12-03 | Settings | A wall of text: show only group titles, each with an info button that explains it | layout | Fixed: titles + (i) with the details and current state |
| 17 | 2026-12-03 | Circles | Can only delete a circle; want to turn one off and back on later | feature | Fixed: F-020 (Turn off / Pause in the circle's ⋮) |
| 18 | 2026-12-03 | Tour (F-014) | Too much at once, nothing sticks. Wanted: 1) the app's goal, 2) a map of the 4 tabs and what each is for, 3) then each tab's key parts; each tab's part can be replayed alone | feature | Built: F-014 change 1 (tour v2) |
| 19 | 2026-12-03 | Reach out | No quick way to add a reconnect: a floating "+" above the tab bar | feature | Fixed: "+" (now on Upcoming, F-021: `btn-upcoming-add`) → pick someone → reconnect sheet |
| 20 | 2026-12-03 | Upcoming | Switch between the list and a month calendar; days with items get dots (one per item, coloured by kind: reconnects, birthdays, name days, other dates) | feature | Fixed: F-021 (calendar first, one job per tab, same rows) |
| 21 | 2026-12-03 | Person form | Save is at the bottom, out of sight: pin it | layout | Fixed: Save pinned under the form, above the keyboard |
| 22 | 2026-12-03 | Settings | Themes to choose from (also to learn which users prefer, counted on the phone, F-017) | feature | Fixed: F-026 (Light / Dark / System and seven colour themes, counted and in the usage report) |
| 23 | 2026-12-03 | Profile | Gift ideas: a list with a "given" checkbox (history), and when adding one, suggestions from ideas noted for anyone (some may fit this person too) | feature | Built: F-022 (gift ideas section after Facts; suggestions in the add sheet) |
| 24 | 2026-12-03 | Tour | "Θυμήσου τα μικρά" doesn't make sense in Greek | wording | Fixed: "Θυμήσου τις λεπτομέρειες" |
| 25 | 2026-12-03 | Reconnect sheet | "Remind me" options are unclear: say what "Όπως ο κύκλος" / Yes / No mean, e.g. "at 18:00" | wording | Fixed: chips say "Όπως ο κύκλος Φίλοι: στις 18:00" / "Ναι, στις 18:00" / "Χωρίς υπενθύμιση" + a help line |
| 26 | 2026-12-03 | Reconnect sheet | With a time set, "Όπως ο κύκλος" showed that time, not "the circle's time" | wording | Fixed: circles have no time of their own (only on / off); the help line now says which time applies and why |
| 27 | 2026-12-03 | Reconnect sheet / circle reminders | Simplify: reconnect reminders are just Yes / No (default Yes); drop the circle setting for reconnects, keep it for dates | UX | Fixed: schema v14 keeps existing behaviour |
| 28 | 2026-12-03 | Reschedule (Greek) | "Μετάθεση" → "Αναβολή", like reminder / alarm apps | wording | Fixed (EN stays "Reschedule") |
| 29 | 2026-12-03 | Reach out cards | Too many buttons wrap onto a second row; "More" should be a ⋮ menu at the top right, like the profile's cards | UX | Fixed: ⋮ holds Αναβολή, Αλλαγή πλάνου, Άλλοι τρόποι επικοινωνίας; the row keeps the preferred ways + Καταγραφή |
| 30 | 2026-12-03 | Upcoming vs Reach out | Same reconnect shows in two styles on two tabs; why both tabs? | UX | Fixed: F-021 (calendar first, one job per tab, same rows) |
| 31 | 2026-12-05 | Upcoming calendar | Today's ring is tight around the number | layout | Fixed: fixed 36 px day circle (F-021 change 1) |
| 32 | 2026-12-05 | Upcoming "+" | Choose what to add: a reconnect, a birthday, a name day, an important date | feature | Fixed: "+" opens a chooser; dates start on the selected day (F-021 change 1) |
| 33 | 2026-12-05 | TalkBack, app in English on a Greek phone | Icon buttons ("+", ⋮, arrows) read by the Greek voice, letter by letter, while tabs used the English one | a11y | Fixed (ISSUE-015): labels instead of tooltips |
| 34 | 2026-12-05 | Upcoming "+" | Read "Add a reconnect", but it adds a reconnect or a date | wording | Fixed: "Add a reconnect or date" |
| 35 | 2026-12-05 | TalkBack, Plan your week | "Sun 6" read literally | a11y | Fixed (ISSUE-016): short dates read in full |
| 36 | 2026-12-05 | TalkBack (phone setup) | Greek spelled letter by letter, even TalkBack's own hints | phone setting | Not the app: install Google's Greek text-to-speech voice (accessibility.md) |
| 37 | 2026-12-13 | "Discard changes?" | Buttons stacked one above the other; the red one too padded | layout | Fixed: side by side sharing the width, less side padding (`AppButton.dense`); long labels wrap, centred |
| 38 | 2026-12-13 | Reach out, "Plan your week" card | Text cramped in its card | layout | Fixed: same margins as the other cards, padding inside, line and link stacked |
