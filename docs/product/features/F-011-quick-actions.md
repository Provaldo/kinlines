# F-011 — Quick actions and "log this?"

- **Status:** Approved (owner, 2026-11-24)
- **Milestone:** M6
- **Personas:** P1, P2
- **Related:** ADR-0017 (opening other apps), BR-QA-*, F-005 (interactions), F-008 (preferred ways), F-009 (Reach
  out), F-010 (contact methods), design/ux-flows.md Flow 1

## Problem / user story
As P1, when Circles tells me to reach out to someone, I want to call or message them in one tap with the app we
actually use, and have the contact logged without typing, so that keeping in touch takes under a minute (vision G1).

## Scope
**In:**
- **Actions:** Call, SMS, Email, and chat in **WhatsApp, Viber, Signal, Telegram** (by number), **Instagram,
  Messenger, Facebook, Telegram, LinkedIn** (by handle/link) — each opens the phone's own app; Circles sends nothing.
- A button appears only when the person has what the action needs **and** the app is installed on this phone
  (BR-QA-01). Order: the person's preferred ways (F-008) first, then the rest.
- **Where** (owner decision 2026-11-24):
  - **Person page:** a row of round buttons under the name (`QuickActionBar`), scrolling if there are many.
  - **Reach out cards:** the preferred ways become buttons next to Log (others under "More").
  - **People list:** long-press a row → a sheet with the actions.
- **Log this?** (owner decision): when the user comes back to Circles after an action, a prompt asks "Log this call
  with Ann?" / "Log this message with Ann?" with the medium prefilled (BR-QA-02): **Log** (one tap; then the usual
  follow-up prompts of F-006) or **Not now**. Opens the full log sheet on "Edit".

**Out (later):**
- Knowing whether the call connected or the message was sent (not possible without reading other apps' data;
  vision non-goal).
- Group chats; video-call deep links (most apps don't offer them reliably).

## UX
- Round 48 dp buttons with the app's generic icon and a text label underneath (never icon alone); disabled actions
  aren't shown. Test ids `qa-<kind>` (components.md).
- "Log this?" is a bottom sheet with the person, medium chip and two buttons; it appears at most once per action.

## Data
No new tables (contact methods from F-010; interactions from F-005).

## Business rules
BR-QA-01 … 03 (new).

## Acceptance criteria
- [ ] **AC1** — With a mobile number and WhatsApp installed, the person page shows Call · SMS · WhatsApp; without
  WhatsApp installed, no WhatsApp button. (BR-QA-01)
- [ ] **AC2** — Each action opens the right app with the right person/number (manual QA per app); Circles makes no
  network call.
- [ ] **AC3** — Preferred ways come first on the person page and are the buttons on Reach out cards.
- [ ] **AC4** — Long-press on a People row opens the actions sheet.
- [ ] **AC5** — Coming back after an action shows "Log this <medium> with <name>?"; Log saves it with that medium
  and now; Not now saves nothing; it doesn't appear if the user didn't leave the app. (BR-QA-02)
- [ ] **AC6** — After logging from the prompt, Reach out and goal status update (F-008/F-009).
- [ ] **AC7** — ADR-0013: buttons have text labels and 48 dp targets; TalkBack reads "Call Ann"; 200% text; Greek.

## Test plan
- Unit: which actions show (methods × installed apps × preferences), URL building per app, medium mapping.
- Widget: acceptance tests with a fake launcher (records URLs, simulates installed apps and app resume).
- Manual QA: `docs/qa/F-011.md` — every app on a real Android phone; iOS via cloud build.

## Open questions
- None.
