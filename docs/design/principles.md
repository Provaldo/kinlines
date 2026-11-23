# Design principles

1. **Warm, personal, calm.** This is about people you love, not a sales CRM. No red-alert guilt UI.
2. **Capture in seconds.** Primary actions (log interaction, add note) are reachable with one thumb, ≤ 3 taps.
3. **Glanceable home.** The Reach-out view answers "who today?" without scrolling, where possible.
4. **Progressive disclosure.** Simple person creation (name + circle). Rich details are added over time.
5. **Consistency over novelty.** One component per job (see `components.md`). Material 3 interaction patterns, custom visual identity.
6. **Accessible by default.** WCAG 2.2 AA contrast, 48dp touch targets, screen-reader labels, dynamic type to 200%.
7. **Platform-respectful.** Platform-adaptive dialogs, pickers, haptics and back navigation where users expect them.

## UX approaches we use
- **Design tokens → theme → components → screens** (atomic design) for consistency.
- **Empty states that teach** (first-run: "Add your first person").
- **Optimistic UI**: local DB writes are instant; no spinners for local actions.
- **Undo instead of confirm** for reversible actions (snackbar with Undo); confirm only destructive and irreversible ones.

Visual direction: see `reference-app.md`. Tokens: `shared/design-tokens/tokens.json`. Catalog: `apps/flutter/widgetbook`.
