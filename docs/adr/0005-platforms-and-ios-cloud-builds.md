# ADR-0005 — Android + iOS from the start; iOS built in the cloud

- **Status:** Accepted
- **Date:** 2026-11-23
- **Deciders:** Owner
- **Scope:** Process

## Context
The owner develops on Windows and has an iPhone but no Mac. Flutter needs Xcode (macOS) to build for iOS.

## Options considered
1. **Codemagic**: Flutter-focused CI with free macOS minutes per month. Handles signing and TestFlight upload.
2. **GitHub Actions macOS runners**: on a private repo, macOS minutes count 10× against the free quota.
3. Rent a cloud Mac or buy a Mac: cost.

## Decision
Day-to-day development and debugging on Android (emulator + device). iOS builds go through **Codemagic** →
TestFlight → the owner's iPhone, at least once per milestone and before every release. This requires an Apple Developer
account (99 USD/yr).

## Consequences
- No live debugging on iOS, so iOS-specific bugs are slower to diagnose. Keep platform-specific code minimal and isolated.
- Use platform-adaptive widgets where it matters (dialogs, switches, date pickers).
- Revisit if a Mac becomes available.
