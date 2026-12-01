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
| 7 | 2026-12-01 | Various | Wording, spacing, sections that should collapse (owner, details to collect) | polish | Open: this pass |
