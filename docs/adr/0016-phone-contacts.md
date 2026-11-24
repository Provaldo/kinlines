# ADR-0016 — Reading phone contacts

- **Status:** Accepted
- **Date:** 2026-11-24
- **Deciders:** Owner
- **Scope:** Product + Flutter

## Context
F-010 imports people from the phone's address book (several at once, owner decision 2026-11-24) and remembers the
link to update them later. That needs read access to contacts on Android (`READ_CONTACTS`) and iOS (Contacts
framework, `NSContactsUsageDescription`). The data is personal: it must stay on the device (ADR-0003) and only the
contacts the user picks are copied.

## Options considered
1. **`flutter_contacts`**: reads contacts (names, phones, emails, birthdays/events, accounts) on Android and iOS,
   with permission handling; widely used, actively maintained, no network.
2. **System contact picker only** (Android `ACTION_PICK`, iOS `CNContactPickerViewController`): no permission, but one
   contact at a time — the owner chose a multi-select list.
3. **Write our own platform channel**: full control, much more code to maintain on two platforms.

## Decision
Option 1, with these rules:
- **Read-only.** Circles never writes to the address book (`WRITE_CONTACTS` not requested).
- **Permission in context:** asked when the user opens Import (explainer first), never at startup. Denied → manual
  entry keeps working; Settings / the import screen explain how to allow it.
- **Copy what's picked, nothing else:** the list is read into memory for the import screen and discarded; only picked
  contacts are stored, in the encrypted database (ADR-0009), with the phone contact id as a link.
- **Messaging-app entries (Android):** a contact's linked accounts (WhatsApp, Viber, Signal, Telegram) mark those
  apps for the number. Verified in the spike below.
- Behind a `ContactsSource` interface (architecture.md), faked in tests.
- `flutter_contacts` is added to `tech-stack.md` (status "in use") in the F-010 PR, after checking its source for
  network calls.

## Spike result (2026-11-24)
`flutter_contacts` 2.6.0, Android 17 emulator, with a contact seeded the way the messaging apps write theirs: one
raw contact per app under the app's account type, holding a name row, a phone row and the app's own data row.

- **Which apps:** `getAll(properties: {name, phone, identifiers})` returns each raw contact's account type in
  `contact.android.identifiers.rawContacts[].account.type` (also `contact.metadata.accounts`): `com.whatsapp`,
  `com.viber.voip`, `org.thoughtcrime.securesms` (Signal), `org.telegram.messenger`. This is a documented property,
  cheap enough to use for the whole import list.
- **Which number:** the number each app uses is the phone row of that app's raw contact. The package exposes it only
  through `get(id, properties: {…, debugData})`, which returns every data row for the contact (Android only; the
  package documents it as "for debugging purposes"). It's used per **picked** contact only, never for the list. If a
  later version drops it, the app falls back to F-010's default (the primary mobile number), so nothing breaks.
  Telegram's own row holds a user id, not a username, so Telegram is marked by number.
- **Duplicate numbers:** the same number shows up once per raw contact (`6912345678` and `+306912345678`); import
  keeps one per normalized value (BR-CONTACT-04).
- **Performance (debug build):** `getAll` of 1,201 contacts with name, phone and identifiers took ~250 ms;
  `get` with debugData ~21 ms per contact.
- **Source check:** no network code; zero runtime dependencies; the plugin's manifest declares no permissions (the
  app adds `READ_CONTACTS` only).
- **iOS:** no equivalent (the Contacts framework doesn't expose other apps' accounts); those apps are marked by hand.
- **Still to confirm:** the seeded data mirrors what the apps are known to write, not a capture from the real apps.
  QA (`docs/qa/F-010.md`) checks it on a real Android phone with WhatsApp / Viber / Signal / Telegram installed.

## Consequences
- Android manifest gets `READ_CONTACTS`; iOS Info.plist gets a localized `NSContactsUsageDescription`.
- Store listings must declare contacts access (privacy policy, M9): read on device, never uploaded.
- The 1,000+ contact list needs a lazy, searchable list (performance test in QA).
