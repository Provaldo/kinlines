# ISSUE-013 - The lock screen showed "Εκκρεμότητα με Κατερίνα σήμερα"

- **Date:** 2026-12-01
- **Area:** android / notifications / privacy
- **Status:** Resolved

## Symptom
On the Samsung A55 a follow-up reminder showed its full text with the person's name on the lock screen, before
unlocking. F-007 AC5 says the lock screen shows only "Circles".

## Root cause
Reminders use Android `visibility: private`, which hides the text only when the user has chosen "hide sensitive
content" for the lock screen. With Samsung's default ("show content") the text shows. A separate public version
would fix it, but `flutter_local_notifications` 23 doesn't offer one. The emulator never showed it because nobody
looked at its lock screen with a reminder that had a name.

## Fix
Owner decision 2026-12-01: no names in notification texts at all. They say only the type and when ("A birthday
tomorrow", "A follow-up for today"); custom date labels are left out too. Tapping still opens the person.
BR-REM-03, F-007 AC5 and ADR-0015 updated.

## Prevention
Privacy rules that rely on an OS setting get checked on a real phone with its default settings.
