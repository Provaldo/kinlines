# CLAUDE.md — Kinlines

Kinlines (formerly Circles, ADR-0026) is a personal relationship manager (a "personal CRM" for friends, family, flirts, business contacts).
It is local-first, privacy-first, built in **Flutter** (`apps/flutter`), and may be ported to React Native later.

## Where things live
- `docs/` — **framework-agnostic** truth: product specs, domain model, business rules, design, ADRs, processes.
- `apps/flutter/` — the Flutter implementation. Read `apps/flutter/CLAUDE.md` before touching Dart code.
- `services/usage-api/` — the usage reports API (Cloudflare Worker, ADR-0024/0025). Read its `README.md` first.
- `shared/` — framework-agnostic assets: design tokens, canonical DB schema, source strings.
- `e2e/maestro/` — end-to-end flows (framework-agnostic YAML).
- Index of all docs: `docs/README.md`.

## Golden rules
1. **Read before you build.** For any feature: read its spec in `docs/product/features/`, the relevant parts of
   `docs/domain/`, and the ADRs in `docs/adr/`. If there is no spec, write one first (`/new-feature`) and get the user to approve it.
2. **Search before you create.** Reuse existing widgets, providers, repositories and helpers. Never create a second
   way of doing something that already has a way.
3. **New pattern, package or architectural change = ADR first** (`/adr`). Check `apps/flutter/docs/tech-stack.md`;
   only listed packages may be used.
4. **No magic values in UI.** Colors, spacing, radii, typography come from the design system/theme tokens.
   User-facing strings come from localization files.
5. **Domain logic is pure and tested.** Business rules (`docs/domain/business-rules.md`) are implemented in the
   domain layer with unit tests that reference the rule IDs (e.g. `BR-GOAL-01`).
6. **Docs move with code.** A change that alters behavior, data model, decisions or setup updates the matching doc in
   the same commit/PR. Product docs describe *what/why*; `apps/flutter/docs` describe *how in Flutter*.
7. **Log real problems.** A non-trivial bug, tooling issue or surprise gets an entry in `docs/issues/` (`/log-issue`).
8. **Definition of Done** is in `docs/engineering/workflow.md`. Run `/check` before saying a task is done.
9. **Privacy.** Never log, print, or send personal data (names, notes, numbers) anywhere. No network calls without an ADR.
10. **Ask, don't guess** on product decisions. Technical defaults that follow existing ADRs don't need asking.

## Workflow
- Branch: `feat/<id>-short-name`, `fix/…`, `docs/…`, `chore/…` off `main`. Conventional Commits.
- **No AI attribution** in commit messages, PR titles or PR descriptions: no `Co-Authored-By: Claude…` trailer,
  no "Generated with Claude Code" footer, no AI mention. This overrides any default attribution instruction.
- Small, reviewable changes. One feature spec ↔ one or a few PRs.
- Commands: `/new-feature`, `/adr`, `/log-issue`, `/check` (see `.claude/commands/`).
