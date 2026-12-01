# Vision

## Problem
People with large social circles lose touch with people they care about. Not out of indifference: there are too
many relationships to track in your head. Details shared in conversation (a nickname, a fear, a sister's name, an
upcoming exam) get forgotten, so the next conversation feels shallower than it should. The same holds at work:
people meet at events and meetings, swap numbers, and lose the context (where, when, what to follow up on).

## Solution
A private, local-first app that:
1. Organizes people into **circles** (Close Friends, Friends, Acquaintances, Flirts, Romantic, Family, Business…).
2. Stores the **things that matter** about each person (facts, important people, important dates).
3. Logs **interactions** (when, through which medium, what was discussed).
4. Lets you plan **follow-ups** ("next time ask about…") with reminders.
5. Applies **communication goals** per circle (and per person) and surfaces who is due or overdue.
6. Makes reaching out **one tap away** (call/SMS/WhatsApp/email via the phone's own apps).
7. **Exchanges contact cards** directly, phone to phone (QR code, share sheet), and records where and when you met
   (F-015).

Positioning (owner, 2026-12-01): **friends first, "remember, don't track"**; professional networking (P2) is
secondary. Details, differentiators and what we don't do: [positioning.md](positioning.md).

## Goals
- G1: Daily use takes under 1 minute ("who should I reach out to today?" → tap → done → log).
- G2: Logging an interaction takes ≤ 3 taps from the person or from a notification.
- G3: Data is private: on-device, encrypted, exportable, no account required.
- G4: Store-ready quality (a11y, i18n, dark mode, crash-free ≥ 99.5%).
- G5: Codebase is a portfolio-grade example of clean Flutter architecture and testing.

## Non-goals (for v1)
- Social network: accounts, feeds, hosted profiles, or any server between users. (Direct, device-to-device card
  exchange is in scope: F-015.)
- Reading message history from WhatsApp/SMS/social apps (not possible on iOS; privacy-hostile).
- Cloud sync and multi-device (planned later, see roadmap).
- Cloud AI. AI runs **on the device only** (owner, 2026-12-01), only after the M11 spike and its ADR, and it only
  proposes: the user confirms everything it extracts.

## Principles
- **Remember, don't track.** The app helps you pay attention to people's lives; it never scores them or you.
- **Respectful, not gamified guilt.** Nudges are gentle; "overdue" is information, not shame. No streaks.
- **The words are yours.** The app never writes messages for you.
- **Fast capture.** Writing a note right after a conversation must be quicker than forgetting it.
- **Privacy first.** Sensitive data stays on device by default.
