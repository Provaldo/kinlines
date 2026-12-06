# ISSUE-018 — "Restored…" shown twice after a merge

- **Date:** 2026-12-06
- **Area:** ui / flutter
- **Status:** Resolved

## Symptom
Debug build, after a successful Merge: the "Restored: N added, M updated" message appeared twice for a moment and
Flutter reported a duplicate-hero assertion. Release builds showed no error, but the message flickered.

## Root cause
`startRestore` showed the message as soon as the restore screen popped its result, while that screen was still
sliding away. Both it and the Backup & data screen are scaffolds of the same `ScaffoldMessenger`, so both showed
the snackbar during the transition.

## Fix
`RestoreScreen.show` returns after the route has fully closed (`route.completed`), so the message is shown on the
Backup & data screen only.

## Prevention
Widget test "ISSUE-018: the message shows once, after the screen closes" pumps the closing frames and fails if the
message appears while the restore screen is still there. Same pattern for any screen that returns a result which
the caller then announces with a snackbar.
