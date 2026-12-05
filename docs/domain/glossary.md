# Glossary

Use these words consistently in docs, code, UI copy and tests.

| Term | Meaning | Code name |
|---|---|---|
| **Person** | Someone in the user's social world. The central entity. (UI may say "connection".) | `Person` |
| **Circle** | A category of relationship (Close Friends, Business…). A person belongs to exactly one primary circle (see BR-CIRCLE-01). | `Circle` |
| **Fact** | A typed piece of knowledge about a person (nickname, inside joke, fear, dream…). | `Fact`, `FactType` |
| **Gift idea** | An idea for a present for a person; ticked as given once given (F-022). | `GiftIdea` |
| **Important person** | Someone important *to* a person (partner, sibling, boss); may link to another Person or be free text. | `PersonLink` |
| **Important date** | A date tied to a person (birthday, anniversary, exam), optionally recurring and with reminders. | `ImportantDate` |
| **Interaction** | A logged communication: when, through which medium, optional notes. | `Interaction` |
| **Medium** | Channel of communication: call, video call, message, social media, email, in person, other. | `Medium` |
| **Follow-up** | A planned future contact with optional topics to talk about. Shown to users as **Reconnect** (EN) / **Επανασύνδεση** (EL): a wish to reconnect, not a task (owner 2026-12-03). | `FollowUp` |
| **Weekly plan** | The people the user chose to connect with in a week (Mon–Sun); stored as follow-ups with `origin = weekly_plan` (F-016). | `WeeklyPlan` |
| **Communication goal** | Desired contact frequency and preferred media, set per circle and optionally overridden per person. | `CommunicationGoal` |
| **Cadence** | The frequency part of a goal, e.g. "2 per week", "1 per month". | `Cadence` |
| **Due / Overdue** | Status derived from the goal and the last interaction (see BR-GOAL-*). Overdue is shown as **Waiting · N days** / **Σε αναμονή · N μέρες**: no blame, find a good moment (owner 2026-12-03). | `ContactStatus` |
| **Reach out** | (EL tab: **Επανασύνδεση**.) The home view listing people who are due/overdue or have follow-ups/dates today. | `ReachOut` |
| **Quick action** | Opening the phone's dialer/SMS/WhatsApp/email for a person. | `QuickAction` |
