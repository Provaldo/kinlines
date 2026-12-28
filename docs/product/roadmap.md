# Roadmap

Status legend: ⬜ not started · 🟨 in progress · ✅ done

| Milestone | Scope | Features | Status |
|---|---|---|---|
| **M0 Foundation** | Repo, docs, ADRs, ✅ Flutter skeleton (flavors, lints, routing, DI, DB), ✅ CI, ✅ design-system skeleton + Widgetbook, ✅ reference-app analysis | — | ✅ |
| **M1 People & Circles** | Create/edit/delete people; circles (default + custom); list grouped/filtered by circle; search | F-001, F-002 | ✅ |
| **M2 Person profile** | Facts (typed), important people (links), important dates | F-003, F-004 | ✅ |
| **M3 Interactions** | Log interaction (medium, date, notes); "last contacted"; timeline | F-005 | ✅ |
| **M4 Follow-ups & reminders** | Follow-ups with topics; local notifications for follow-ups and important dates | F-006, F-007 | ✅ |
| **M5 Goals & Reach-out** | Communication goals per circle + per-person override; preferred media; due/overdue; "Reach out" home dashboard | F-008, F-009 | ✅ |
| **M6 Phone integration** | Import/link phone contacts; quick actions: call, SMS, WhatsApp, email; log after action | F-010, F-011 | ✅ |
| **M7 Contact exchange** | My card(s); share my card / a person by QR code or share sheet (vCard); scan or open received cards; "Met at / Met on". NFC deferred (owner 2026-11-24) | F-015 | ✅ |
| **M8 Security & data** | App lock (biometric or PIN, user's choice; re-lock after 1 min by default, a setting), encrypted backup export / import (merge by default, replace behind a deliberate step), delete all data | F-012, F-013 | ✅ |
| **M9 Release** | Onboarding tour (F-014: read-only spotlight tour over sample data, incl. the Contact goals page — owner request 2026-11-23), a11y + l10n pass, store listing, privacy policy, internal → closed → public release | F-014 | 🟨 done: tour (F-014), Greek/a11y, name + brand (Kinlines, ADR-0026), privacy policy, Play listing + graphics, iOS TestFlight (Codemagic), App Store screenshots + header art. 0.2.0 on Play internal testing and in App Store review (2026-12-27). Open: Play closed test (started 2026-12-27, 4 of 12 testers), App Store approval, Greek initials fix (then retake the Greek screenshots) |
| **M10 Weekly rhythm** | Positioning (friends first, "remember, don't track": [positioning.md](positioning.md)); rename + rebrand (owner) and a copy pass; Sunday planning ritual; a phone polish pass ([qa/device-polish.md](../qa/device-polish.md)); on-device usage insights + feature feedback form for the friends test | F-016, F-017, F-020, F-021, F-022, F-023, F-024, F-026 (+ F-014 change 1) | 🟨 positioning, F-016, F-017, F-020, F-021, F-022, F-023, F-024, F-026 (themes), rename + rebrand (Kinlines, ADR-0026) done; copy pass open |
| **M11 On-device AI capture** | Spike (~1 week, Samsung A55): on-device speech-to-text + a small model on ~20 sample debriefs, measuring accuracy, speed, memory, size, Greek → ADR. Then life events ("what's going on in their life") and the voice debrief with a review screen + an evaluation suite in CI | F-018, F-019 | ⬜ |
| **Later** | "How to be there" guidance cards, gathering + introduction suggestions, pre-meeting brief, gratitude notes, cloud sync (E2E-encrypted), home-screen widgets, React Native port | — | ⬜ |

Feature IDs are reserved here and specified in `features/` when the milestone starts.
