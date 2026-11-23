# ADR-0009 — drift (SQLite) with SQLCipher encryption

- **Status:** Accepted
- **Date:** 2026-11-23
- **Deciders:** Owner
- **Scope:** Flutter

## Options considered
1. **drift + SQLCipher**: typed SQL, reactive streams, versioned migrations with generated migration tests, encryption at rest. The data is relational (people ↔ interactions ↔ goals), so SQL fits.
2. **Isar / Hive / ObjectBox**: NoSQL, weaker for relational queries, and some have an uncertain maintenance status.
3. **Raw sqflite**: no type safety.

## Decision
drift with SQLCipher. A random 256-bit DB key is generated on first launch and stored in `flutter_secure_storage`
(Android Keystore / iOS Keychain). The schema mirrors `shared/db/schema.sql`.

## Consequences
Every schema change means a drift schema version bump, a migration, a migration test, and updates to `data-model.md` and `schema.sql`.

## Implementation note (2026-11-23)
`sqlcipher_flutter_libs` reached end of life. SQLCipher now comes from `package:sqlite3`'s build hook, selected with
`hooks: user_defines: sqlite3: source: sqlcipher` in `pubspec.yaml`. The decision is unchanged. On open, the app checks
`PRAGMA cipher_version` and refuses to run on plain SQLite. The SQLCipher build links OpenSSL on Android; its license
goes into the app's open-source notices before release.
