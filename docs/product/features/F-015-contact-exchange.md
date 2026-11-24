# F-015 — My card and contact exchange

- **Status:** Approved (owner, 2026-11-24)
- **Milestone:** M7
- **Personas:** P2 (primary for this feature), P1
- **Related:** ADR-0019, ADR-0003 (local-first), ADR-0016 (phone contacts, read-only), BR-CARD-*,
  BR-CONTACT-03/04, F-001 (people), F-006 (follow-ups), F-010 (contact methods)

## Problem / user story
As P2, when I meet someone (an event, a meeting, a client visit), I want to swap contact details in a few seconds
and have them land in Circles with **where and when we met**, so that the relationship starts with context and
Circles reminds me to follow up. As P1, I want to send a friend's number to someone who asks for it without
copying it by hand.

Owner direction (2026-11-24): Circles stays **personal first, with P2 co-primary**; contact exchange is the entry
point for professional use. **NFC is deferred.** This is a new **M7**, before security.

## Scope
**In:**
- **My card** (Settings → My card; also People tab "+" → Share my card): my name, title and company, a short line
  ("What I do"), and the numbers / emails / app handles I choose (same kinds as F-010). **Several cards** (e.g.
  "Work" and "Personal"), one marked default.
- **Share my card:**
  - **QR code** on screen, holding the card itself as a vCard (any phone camera can read it and add the contact,
    with or without Circles). Screen stays on and at full brightness while shown.
  - **Share sheet:** a `.vcf` file plus a plain-text version, through any app the phone offers (WhatsApp, Viber,
    email, SMS…).
- **Share a person** (person page menu → Share contact): pick which of their numbers / emails / handles to include,
  **confirm** ("You're about to share Ann's details with someone else", owner decision 2026-11-24), then QR or share
  sheet. Only contact details are shared (BR-CARD-01).
- **Receive a card:**
  - **Scan** in Circles (People "+" → Scan a card): camera, asked in context with an explainer like F-010.
  - **Open a `.vcf`** that someone sent (from WhatsApp, email, files…): Circles appears in the phone's "Open with"
    / share list.
  - A **"New contact" screen** shows what was received; the user picks the circle, adds **Met at** (free text,
    e.g. "Web Summit") and **Met on** (default today), and optionally a first **follow-up** (F-006); then **Add**.
  - **Already in Circles** (same number or email, BR-CONTACT-04): offer **Update <name>** (adds what's new,
    BR-CONTACT-03) instead of a duplicate.
- **Met at / Met on** on every person: shown on the person page ("Met at Web Summit · 12 Nov 2026") and editable in
  the person form (also for people added by hand or imported).

**Out (later):**
- **NFC** (deferred, owner 2026-11-24): iPhones can't exchange with phones over NFC; Android-only would be uneven.
- **Hosted profile links** (a web page per card): needs a server and accounts (ADR-0003, vision non-goal).
- **Saving received cards to the phone's contacts:** needs `WRITE_CONTACTS` (ADR-0016 is read-only). Later,
  with an ADR.
- Photos / logos on cards; scanning **paper** business cards (OCR); Bluetooth / nearby exchange.

## UX
- **My card screen:** card preview (name, title · company, chips of the included methods) with **Show QR** and
  **Share**; Edit; switch between cards.
- **QR screen:** large QR on a light surface in both themes (scanners need contrast), the card's name above it,
  "Share as file instead" below.
- **Scan screen:** camera viewfinder; a QR that isn't a contact card says so ("This QR code isn't a contact card").
- **New contact screen** (from scan or file): received name and methods (each can be unticked), circle chips,
  Met at, Met on, "Add a follow-up" toggle → **Add** → lands on the new person's page (like F-001).
- Flows: `design/ux-flows.md` Flow 5 (exchange at an event) is added with this spec.

## Data
- New table `my_cards`: `id`, `label` ("Work"), `first_name`, `last_name?`, `title?`, `company?`, `note?`,
  `methods` (JSON list of `{kind, value, label?}`), `is_default`, `sort_order`, timestamps.
- `people`: new `met_where?` (text), `met_on?` (`YYYY-MM-DD`, local day).
- Received title / company are stored as an **occupation** fact (F-003), so nothing new is needed for them.
- Schema v11. Nothing received is kept except what the user adds (like F-010).

## Business rules
BR-CARD-01 … 05 (new, Proposed).

## Acceptance criteria
- [ ] **AC1** — I can create, edit and delete cards (label, name, title, company, note, chosen methods) and mark
  one default.
- [ ] **AC2** — Show QR displays a code that a phone's own camera reads as a contact with the same name, title,
  company and methods (manual QA: Android camera, iPhone camera).
- [ ] **AC3** — Share sends a `.vcf` and a text version through the share sheet. (BR-CARD-02)
- [ ] **AC4** — Share contact on a person asks for confirmation first, then shares only the details I tick; never
  notes, facts, dates, interactions, important people or circle. Cancelling shares nothing. (BR-CARD-01/06)
- [ ] **AC5** — Scanning a contact QR opens New contact with the received details; a non-contact QR says so; the
  camera is asked for only after an explainer, and denying it leaves "Open a file" as the way in.
- [ ] **AC6** — Opening a `.vcf` sent from another app opens New contact (one card; several cards → a list to pick
  from).
- [ ] **AC7** — Add creates the person with the circle, methods, occupation fact, Met at / Met on and the optional
  follow-up, and opens their page. (BR-CARD-03/04)
- [ ] **AC8** — A card whose number or email matches someone in Circles offers Update instead; updating adds only
  what's new. (BR-CARD-03, BR-CONTACT-03)
- [ ] **AC9** — Met at / Met on can be set on any person and show on their page.
- [ ] **AC10** — A card too big for a readable QR says so and offers sharing as a file. (BR-CARD-05)
- [ ] **AC11** — ADR-0013: TalkBack, 200% text, light/dark (QR stays dark-on-light), Greek.

## Test plan
- Unit: vCard build/parse round trip (incl. Greek names, all method kinds), BR-CARD-* (what's included, matching,
  size limit).
- Drift: `my_cards` repository, v10 → v11 migration.
- Widget: acceptance tests with fake scanner / share / incoming-file services.
- Manual QA: `docs/qa/F-015.md`: QR read by the stock camera on Android and iPhone; `.vcf` via WhatsApp, Viber,
  email; Circles ↔ Circles on two devices.

## Open questions
- ~~Several cards or one?~~ Several from the start (owner, 2026-11-24).
- ~~Confirm before sharing a person?~~ Yes (owner, 2026-11-24): BR-CARD-06.
