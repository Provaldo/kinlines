# ISSUE-008 — `ref.read(provider.future)` never completes when nothing listens

- **Date:** 2026-11-24
- **Area:** state (Riverpod 3)
- **Status:** Resolved

## Symptom
Importing contacts hung: tests timed out after 30 s and the import screen kept its spinner. Unit tests of
`phoneRegionProvider` with `container.read(phoneRegionProvider.future)` also timed out; the one that called
`container.listen` first passed.

## Root cause
Riverpod 3 pauses providers that have no listeners, `keepAlive` or not. `phoneRegionProvider` awaits
`phoneRegionSettingProvider.future` (a stream provider). A one-off `ref.read(...future)` from a Notifier method adds no
listener, so the stream provider stays paused and the future never completes.

## Fix
One-off reads go to the sources directly: `PhoneRegionController.current()` reads the settings stream's `.first` and
the device region (F-010 import PR). Providers stay for the UI, which `watch`es them.

## Prevention
- In Notifier methods, don't `await ref.read(x.future)` of a provider built on other async providers unless the UI is
  known to listen; read the repository (or add a `current()` method) instead.
- Provider unit tests `container.listen(...)` before reading `.future`, like the UI would.
