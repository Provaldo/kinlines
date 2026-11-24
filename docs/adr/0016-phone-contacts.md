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
- **Messaging-app entries (Android):** if the package exposes a contact's linked accounts (WhatsApp, Viber, Signal,
  Telegram), they mark those apps for the number. To be verified in a spike before F-010 is built; otherwise those
  apps are marked by hand.
- Behind a `ContactsSource` interface (architecture.md), faked in tests.
- `flutter_contacts` is added to `tech-stack.md` (status "in use") in the F-010 PR, after checking its source for
  network calls.

## Consequences
- Android manifest gets `READ_CONTACTS`; iOS Info.plist gets a localized `NSContactsUsageDescription`.
- Store listings must declare contacts access (privacy policy, M8): read on device, never uploaded.
- The 1,000+ contact list needs a lazy, searchable list (performance test in QA).
