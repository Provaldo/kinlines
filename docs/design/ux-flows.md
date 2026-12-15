# UX flows

Navigation (target): bottom navigation with **Reach out** (home) · **People** · **Upcoming** (dates & follow-ups) · **Settings**.
On a tab's main page, a sideways swipe also moves to the next tab (F-024).
Tabs appear when their milestone ships: M1 showed **People · Settings** (F-001); M2 adds **Upcoming** (F-004);
M5 adds **Reach out** as the first tab and home (F-009).
A "+" action on the People tab opens: Add person / Log interaction (F-005); Add follow-up joins in M4.

## Flow 1 — Daily reach-out (core loop)
Open app → Reach-out list (BR-REACH-01) → tap person → Quick action (call/WhatsApp) → return to app →
"Log this interaction?" prompt (medium prefilled) → optional note → done.

## Flow 2 — Capture after a conversation
Notification or "+" → Log interaction → pick person (recent first) → medium, date (default now) → notes →
optional "Add follow-up" (date + topics) → save.

## Flow 3 — Add a person
"+" → Add person → name, circle (required) → optional: import from phone contacts, birthday → save →
lands on the profile with prompts to add facts.

## Flow 4 — Set goals
Settings → Contact goals → circle → goal (n per period, on/off, preferred media) (F-008). Person page → "Contact
goal" row → Circle goal / Custom / No goal. Birthday reminders are per circle under Reminders (F-007).

## Flow 5 — Exchange at an event (F-015)
Meet someone → People "+" → Share my card (QR) **or** Scan a card → New contact: circle, Met at (prefilled from the
last one used that day), Met on = today, optional follow-up → Add → person page. Later the follow-up appears in
Upcoming and Reach out.

## Flow 0 — First launch (F-014)
Open Kinlines → the tour starts on Reach out with sample people: each step dims the page, circles one element and
explains it (Next / Skip) → Reach out, People, a person, Upcoming, Settings, Contact goals, Reminders → Done → the
real, empty app. Skip asks first. Settings → Take the tour replays it.

## Flow 6 — New phone (F-013)
Old phone: Settings → Backup & data → Back up now → password → Save to device (Drive) or Share (email to myself).
New phone: install Kinlines → Settings → Backup & data → Restore from a backup → pick the file → password → Merge
into my data → reminders are scheduled again. Turn the app lock back on (it's never in the backup).

_Flows are refined in each feature spec; wireframes are added once the visual direction is set._
