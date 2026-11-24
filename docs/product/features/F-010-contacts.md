# F-010 — Contact methods and phone-contact import

- **Status:** Approved (owner, 2026-11-24)
- **Milestone:** M6
- **Personas:** P1, P2
- **Related:** ADR-0016 (phone contacts), BR-CONTACT-*, F-001 (people), F-004 (dates), F-011 (quick actions)

## Problem / user story
As P1, I want my people's numbers, emails and messaging handles in Circles, and to bring people in from my phone's
contacts in one go, so that I don't type everything twice and can reach them from the app (F-011).

## Scope
**In:**
- **Contact methods on a person** (person form + a "Contact" section on the person page):
  - **Phone numbers** (label: mobile / home / work / other; one marked primary). Number-based apps (WhatsApp,
    Viber, Signal, Telegram) use a number; by default the primary mobile number, or a number chosen per app.
  - **Emails** (label, primary).
  - **Handles** for apps that need one: **Instagram**, **Messenger**, **Facebook**, **Telegram username**,
    **LinkedIn**, **Other** (free label + link/handle).
- **Import from phone contacts** (owner decision 2026-11-24):
  - People tab "+" → **Import from contacts**: asks for the contacts permission once (explainer first, like
    reminders), then a searchable list of phone contacts with checkboxes, a circle picker for the selection and
    **Import**. Contacts already in Circles are marked "Already in Circles" and can't be picked twice.
  - "Add person" form: **Import from phone** fills the form from one contact.
  - What's copied: first / last name, nickname, phone numbers, emails, **birthday** (as an important date, BR-DATE-*),
    and — on Android, if the contact has them — entries that WhatsApp / Viber / Signal / Telegram add to it, which
    mark those apps for that number. A **link** to the phone contact is remembered.
  - **Copy + remember link** (owner decision): Circles keeps its own encrypted copy; it keeps working if the phone
    contact is deleted or the permission is revoked. Person page menu → **Update from phone** merges new numbers and
    emails in (BR-CONTACT-03).
- Denied permission: import isn't available; a short explanation links to system settings. Manual entry always works.
- **Settings → Country for phone numbers** (owner decision 2026-11-24, ADR-0018): Automatic (the SIM's country on
  Android, else the phone's language region) or a picked country; used for numbers without a country code
  (BR-CONTACT-04).

**Out (later):**
- Two-way sync (writing back to the phone's contacts); automatic background sync; contact photos (later, with an ADR
  on storing images).
- Merging duplicate people inside Circles.

## UX
- Person form: "Contact" group with "+ Phone", "+ Email", "+ Other app" rows; each row has a label chip and remove.
- Person page: "Contact" section listing methods (tap → the matching quick action, F-011; long-press → copy).
- Import screen (`screen-import-contacts`): search field, list (name + first number), checkbox, "Already in Circles"
  rows disabled; bottom bar "Add 3 people to [Friends ▾]" → Import → snackbar "3 people added".

## Data
- New table `contact_methods` (data-model.md `ContactMethod`): `id`, `person_id`, `kind` (phone | email | whatsapp |
  viber | signal | telegram | instagram | messenger | facebook | linkedin | other), `value` (number as entered, email,
  handle or link), `label?`, `is_primary`, timestamps. For whatsapp / viber / signal / telegram, `value` is the number
  that app uses (or a Telegram username); without one, the primary mobile number is used.
- `people.phone_contact_id` (already in the model) is added; plus `phone_contact_synced_at`.
- Schema v10.

## Business rules
BR-CONTACT-01 … 04 (new).

## Acceptance criteria
- [ ] **AC1** — Phone numbers, emails and handles can be added, labelled, set as primary, edited and removed; they're
  stored encrypted like the rest (ADR-0009).
- [ ] **AC2** — Import asks for permission after an explainer; denied → explanation + link to settings, nothing breaks.
- [ ] **AC3** — Picking 3 contacts and a circle adds 3 people with names, numbers, emails and birthdays; contacts
  already in Circles show "Already in Circles". (BR-CONTACT-01/02)
- [ ] **AC4** — "Import from phone" on the Add person form fills it from one contact.
- [ ] **AC5** — Update from phone adds new numbers/emails and never deletes or overwrites what was edited in Circles.
  (BR-CONTACT-03)
- [ ] **AC6** — Deleting the phone contact or revoking the permission leaves the person and their methods intact.
- [ ] **AC7** — Numbers are normalized for links (+30 69… from 69… with the phone's region) but shown as entered.
  (BR-CONTACT-04)
- [ ] **AC8** — ADR-0013: TalkBack, 200% text, light/dark, Greek; the import list works with 1,000+ contacts.
- [ ] **AC9** — Settings → Country for phone numbers shows Automatic (with the detected country) and the supported
  countries; picking Greece makes `69…` and `+30 69…` the same number on import. (BR-CONTACT-04, ADR-0018)

## Test plan
- Unit: import mapping, duplicate detection, merge rules, number normalization (BR-CONTACT-*).
- Drift: repository + v9 → v10 migration test.
- Widget: acceptance tests with a fake contacts source (no plugin in tests).
- Manual QA: `docs/qa/F-010.md` (real phone contacts on the emulator and a real device).

## Open questions
- ~~Whether the contacts package exposes the WhatsApp / Viber / Signal / Telegram entries on Android~~ — yes
  (ADR-0016 spike, 2026-11-24): the apps and the number each uses are read on import; on iOS they're marked by hand.
  To confirm on a real phone in QA.
