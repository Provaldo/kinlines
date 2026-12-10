# ADR-0003 — Local-first, encrypted on-device data; sync later

- **Status:** Accepted
- **Date:** 2026-11-23
- **Deciders:** Owner
- **Scope:** Product

## Context
The app stores highly sensitive personal data about third parties (fears, romantic notes, health). It must work
offline. Publishing to stores raises GDPR, privacy-label and security obligations.

## Options considered
1. **Local-first now, optional sync later**: private, fast, offline, no accounts or servers. Risk: data loss if the phone is lost → mitigated by encrypted export/backup.
2. **Cloud backend from day 1** (Supabase/Firebase): multi-device, but adds auth, hosting, data-processor obligations and breach risk early.
3. **Local only forever**: simplest but limits the product.

## Decision
Option 1. On-device SQLite encrypted at rest, key in the platform keystore. The schema is sync-ready from day 1
(UUID ids, `updated_at`, soft deletes). Cloud sync (preferably end-to-end encrypted) gets its own ADR later.

## Consequences
- No network code in v1, and the simplest privacy policy ("data never leaves your device unless you export it").
- Backup/export (F-013) is essential before public release.

## Amendment (2026-12-10): ADR-0024
"No network code in v1" now has one exception: the usage report, sent to our own endpoint only when the user
taps Send (ADR-0024). People's data still never leaves the device unless the user exports it.
