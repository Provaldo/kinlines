# Workflow

## Feature lifecycle
1. **Spec**: `docs/product/features/F-xxx.md` from the template, with acceptance criteria. The owner approves it.
2. **Domain**: add/confirm entities (`data-model.md`, `schema.sql`) and rules (`business-rules.md`).
3. **Decide**: anything new (package, pattern) → ADR.
4. **Branch**: `feat/F-xxx-short-name`.
5. **Build bottom-up, test-first** (see testing-strategy.md "Approach"): domain (TDD) → data (TDD) →
   controllers → presentation (acceptance test per AC first) → Maestro flow.
6. **QA**: run the manual checklist `docs/qa/F-xxx.md` on Android. On iOS at milestone end.
7. **PR**: CI green, self-review with `/code-review`, merge (squash).
8. **Close**: spec status → Done, roadmap updated, CHANGELOG via the release tooling.

## Commits: Conventional Commits
`feat(people): add circle filter` · `fix(reminders): handle Feb 29` · `docs(adr): add ADR-0012` ·
`test: …` · `refactor: …` · `chore: …` · `ci: …`. Breaking changes: `feat!:`.
Commit messages and PRs contain **no AI attribution** (no co-author trailers or "generated with" footers).

## Branching
Trunk-based: short-lived branches off `main`, squash-merge, `main` always releasable.

## Definition of Done
- [ ] Acceptance criteria of the spec are met and each one is covered by a test.
- [ ] `dart format` clean, `flutter analyze` zero issues.
- [ ] Unit/widget tests green, coverage gate passes; goldens updated intentionally.
- [ ] No hard-coded colors/sizes/strings; new UI uses design-system components; accessibility labels set.
- [ ] Light and dark mode checked; large text (200%) checked.
- [ ] Docs updated (spec, domain, ADR, tech-stack, issues) in the same PR.
- [ ] No personal data in logs. No new network calls without an ADR.

## Working with Claude
- Start each session with a concrete goal ("implement F-003 AC1–AC3").
- Claude reads `CLAUDE.md`, `apps/flutter/CLAUDE.md`, the spec and the ADRs before coding.
- Prefer plan mode for anything touching more than ~3 files.
- At session end: `/check`, then commit with a conventional message.
