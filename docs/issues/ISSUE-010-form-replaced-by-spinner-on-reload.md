# ISSUE-010 - "Save plan" saved but the planning screen stayed open

- **Date:** 2026-12-01
- **Area:** flutter / riverpod / presentation
- **Status:** Resolved

## Symptom
On the emulator, tapping "Save plan" (F-016) saved the plan but did not close the screen: it jumped back to the
top with the person shown as chosen. Widget tests passed.

## Root cause
The screen matched only `AsyncData` from `weeklyPlanViewProvider` and showed a spinner for anything else. Saving
changes the follow-ups, so the provider recomputes: with the real (drift) database that takes a moment, during which
Riverpod reports `AsyncLoading` *with the previous value*. The spinner replaced the form, the form's `State` was
disposed, and `if (!mounted) return;` skipped `context.pop()`. The test fakes emit synchronously, so the loading
state never appeared in tests.

## Fix
Match `AsyncValue(:final value?)` (keep showing the form while reloading) and read `GoRouter.of(context)` before the
`await`, then pop through it.

## Prevention
Screens that hold user edits render from `AsyncValue(:final value?)`, not `AsyncData`, so a reload never replaces
them; navigation after an `await` uses objects read before it (like the root navigator in F-006). Check save-and-close
flows on a device.
