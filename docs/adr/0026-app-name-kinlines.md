# ADR-0026 — The app is named Kinlines

- **Status:** Accepted
- **Date:** 2026-12-13 (amended 2026-12-15: internal names)
- **Deciders:** Owner
- **Scope:** Product + Flutter + service

## Context
"Circles" is simple, but at least four Play Store apps use the same or a very similar name, so the app is hard to find
and the name can't be protected. The name has to be settled before the first store release: the store package id can
never change after that, and the usage API address (ADR-0024) goes into the app. Nothing is published yet, so a
rename now costs only code and docs.

The owner's idea for the brand: lives are lines, and the moments people share are where the lines touch; lines that
keep wrapping around each other are stronger together ("they have your back"). Logo: three curved lines moving around
each other and touching at points. The app's job is plain: help people keep in touch and remember what matters. The
person does the caring; the app makes it easier.

## Options considered
1. **Keep "Circles"**: no work, but crowded and not protectable.
2. **Lifelines**: says the purpose beautifully, but five Play apps use it, one of them a birthday-reminder app for
   the people in your life, plus a known game series and several trademarks. Adding a word ("Lifeline Connections")
   doesn't help: people search the word they remember, and long names are cut under the icon.
3. **Greek or invented names** (Mitos, Braid, Lifeweave, Kinlines…): Kinlines was checked on 2026-12-13: no app,
   no trademark found (US records via Justia; EU TMview still to do), `kinlines.com/.app/.org/.gr` have no DNS,
   GitHub name free. Other uses are unrelated (an Indian shipping company, a small family-tree hobby project).

## Decision
**Kinlines** ("kin" = your people, "lines" = the lines of your lives). "Lifelines" lives on in the tagline.

| | English | Greek |
|---|---|---|
| App name (under the icon) | Kinlines | Kinlines (not translated) |
| Store title (≤ 30) | Kinlines: Keep in touch | Kinlines: Κράτα επαφές |
| Store short description (≤ 80) | Keep in touch and remember what matters to your people. Private, on your phone. | Κράτα επαφή με τους ανθρώπους σου, θυμήσου ό,τι μετράει. Μόνο στο κινητό σου. |
| Tagline (website, privacy page) | Keep your lifelines strong. | — (to write with the website) |

Greek uses the natural "Κράτα επαφές", not a translation of "Keep in touch" (owner). The short description (77
characters) is the owner's wording.

**What changes (everything a user or the stores see):**
- **Package id:** `app.kinlines` (Android `applicationId`, iOS bundle id); the dev flavor is `app.kinlines.dev`.
  The stores need it unique, not backed by a domain, so no domain is bought now (owner, 2026-12-13). If one is
  bought later, `kinlines.app` matches the id; another domain changes nothing.
- **Display name and user-facing text:** `app_title` in en/el, iOS `CFBundleDisplayName`/`CFBundleName` and the
  permission texts in `Info.plist`, any string that says "Circles" meaning the app.
- **Backup files:** new files are `kinlines-backup-YYYY-MM-DD.kinlinesbackup`; opening still accepts
  `.circlesbackup` so the owner's existing backups keep working (ADR-0021).
- **Usage API address:** Worker renamed `kinlines-usage`; account subdomain set to a neutral owner name
  (e.g. `provaldo`) so it never depends on an app name: `https://kinlines-usage.provaldo.workers.dev`. The old
  `circles-usage-api` Worker is deleted. The D1 database keeps its name (`circles-usage`): it is never seen and
  renaming means recreating it.
- **Docs:** product docs, README and CLAUDE.md say Kinlines.

**Internal names (amended 2026-12-15, owner):** first kept as "circles" because nobody sees them, but the repository
goes public for job applications and a reader of the code should see one name. Nothing is published, so renaming
now breaks nothing for users.
- **Renamed:** the GitHub repository (`Provaldo/kinlines`; GitHub redirects the old URL, so a new repo must never take
  the name `circles`), the local folder, the Dart package (`kinlines`, `kinlines_widgetbook`), the Android namespace
  and Kotlin package (`app.kinlines`; widgetbook `app.kinlines.widgetbook`), the platform channels
  (`app.kinlines/device`, `/files`, `/incoming`), the notification group key, the usage API headers
  (`X-Kinlines-Key`, `X-Kinlines-Signature`) and the usage API's npm package name.
- **Headers:** the Worker accepts `X-Kinlines-*` and, as a fallback, `X-Circles-*` from builds made before the
  rename. Deploy the Worker before installing a build that sends the new names; drop the fallback once no install
  sends the old ones.
- **Kept:** the database file `circles.db` and its key names in the keystore (`circles.db.key.*`): renaming them on
  an existing install would need migration code to find the data again, for a name nobody sees. The D1 database
  `circles-usage` (see above). Old issue logs keep the names they recorded. **The circles feature** (groups of
  people) keeps its name: it is a feature, not the brand.

## Consequences
- Positive: an original, searchable name with a clear story, a logo idea, free domains; decided before anything is
  published, so nothing breaks for users.
- Negative / trade-offs: a new package id is a new app on the phone: the owner's test install must be backed up,
  the new app installed, and the backup restored (the old one then uninstalled). Inside the code only the database file,
  its key names and the D1 database keep "circles" (amendment above). Pronunciation in Greek ("Κίνλαϊνς") is a little foreign.
- Follow-ups: a domain only when a website or email needs one (the privacy policy can live on GitHub Pages); EU trademark search on TMview before
  launch (registration optional, later); the rename PR (ids, strings, backup name, docs); rename the Worker and the
  account subdomain, then put the address in the app; the logo (three curved lines); the privacy policy page under
  the new name.
