# Positioning

- **Status:** Approved direction (owner, 2026-11-28 / 2026-12-01). The name and brand are still open (owner).
- **Related:** [vision.md](vision.md), [personas.md](personas.md), [roadmap.md](roadmap.md)

## One line
**Remember the little things about the people you care about.** Working tagline (owner's name idea, not final):
*Heartplace: remember the little things, let your friendships flourish.*

## Who it is for
Friends first: people who care about many relationships and want to show up for them (P1, P3). Professional
networking (P2) is a **secondary** audience: the app keeps working for it, but decisions favor friendships.

## The stance: remember, don't track
The friend-tracker market has many apps that do "notes + contacts + reminders" (Keepsake, Amato, Friendzone, Monica…),
and none has broken out. Why they stall (our reading, 2026-11-28):

1. **The pain is quiet.** Forgetting a friend's exam costs nothing today, so people don't adopt a tool for it.
2. **Value depends on typing after the moment.** Users stop entering things in week 2–3 and the app empties out.
3. **It feels like managing people.** A friend CRM is something people hide, so it doesn't spread.
4. **Good enough is free.** WhatsApp, calendar birthdays and notes cover most of the need.

Our answer to each:

| Reason they stall | Our answer |
|---|---|
| Quiet pain | Nudges with a **reason from their life** ("Nikos's interview was yesterday"), not a cadence counter. |
| Typing after the moment | **Voice debrief** with on-device AI that proposes notes, dates and follow-ups for the user to confirm. A **weekly ritual** instead of constant logging. Value on day 1 from contacts (birthdays, name days). |
| Feels like managing people | Warm brand and copy. No scores, no streaks, no "overdue" shame. The app helps you pay attention; it never scores your friends. |
| Good enough is free | Things the free tools can't do: what's going on in each person's life, what to ask next, name days, privacy you can verify. |

## What we deliberately don't do
- **No streaks, scores or leaderboards.** "Overdue" is information, never shame.
- **No AI writing your messages.** The app helps you remember; the words are yours.
- **No psychological profiling.** AI only organizes what you said; it never draws conclusions about a friend.
- **No account, no cloud, no internet.** The release app has no INTERNET permission (ADR-0019). Any AI runs on the
  device (owner decision 2026-12-01; an ADR follows the spike).
- **No silent changes.** Anything the AI extracts is a proposal the user keeps, edits or drops.

## Differentiators
1. **Truly private**, and you can check it: no account, no internet permission, encrypted on the device.
2. **Remembering what's going on in someone's life**: life events with a moment to come back to them.
3. **On-device AI capture**: speak for 30 seconds after a conversation; nothing leaves the phone.
4. **Greek-first**: name days, Greek search, full Greek translation.

## Success, in order (owner, 2026-12-01)
1. **Get hired**: a portfolio project showing clean architecture, testing and edge AI (with an evaluation suite).
2. **Be a better friend**: the owner uses it every week.
3. **Many users**: proven first with 5–10 friends (week 1 vs week 3 use, measured by F-017).

## Validation plan
After F-016 (weekly planning) and F-017 (usage insights and feedback), 5–10 friends use the app for 3 weeks. The
question: **do they still use it in week 3?** If yes, build the AI capture (M11). If they drop off in week 2, the
format is the problem: ship it as a portfolio piece and personal tool, and rethink the approach.

## Parked ideas (later)
- "How to be there" guidance cards per kind of life event (owner 2026-12-01: later).
- Gathering suggestions ("you haven't seen these three: host a dinner?") and introductions between friends.
- A pre-meeting brief on the person page.
- Gratitude notes ("Nikos helped you move: did you thank him?").
