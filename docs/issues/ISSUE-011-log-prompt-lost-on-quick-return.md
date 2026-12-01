# ISSUE-011 - "Log this?" asked after the first Viber chat, not the second

- **Date:** 2026-12-01
- **Area:** flutter / android / lifecycle
- **Status:** Resolved

## Symptom
On a Samsung A55 (Android 17), Call and SMS always asked "Log this?" on return. Viber asked only the first time;
opening Viber again and coming back asked nothing.

## Root cause
"Log this?" waits for the app to really leave the foreground (hidden/paused) and then return. When Viber is already
running, Android shows its routing activity first: Circles goes `inactive → resumed` for a moment before Viber's chat
appears. That short `resumed` reached `takeReturned()`, which saw "never left" and dropped the pending action, so the
real return later had nothing to ask about. A cold Viber start covers Circles at once, so the first time worked.

## Fix
`takeReturned()` keeps a launch that hasn't left yet for 30 seconds (`QuickActionsController.leaveWindow`) instead of
dropping it at the first `resumed`. Test: "ISSUE-011 a short return before the app opens…".

## Prevention
Lifecycle flows are checked on a real phone with the apps already running, not only cold. Don't treat one `resumed`
as the end of an outside action.
