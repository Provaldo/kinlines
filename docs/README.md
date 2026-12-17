# Documentation index

Everything in `docs/` is **framework-agnostic**: it must stay true if the app is rebuilt in React Native.
Framework-specific "how" lives in `apps/<framework>/docs/`.

## Map
| Folder | Purpose | Key files |
|---|---|---|
| `product/` | Why the app exists, for whom, what it does | [vision](product/vision.md), [personas](product/personas.md), [positioning](product/positioning.md), [roadmap](product/roadmap.md), [features/](product/features/README.md) |
| `domain/` | The model of the problem, independent of UI or code | [glossary](domain/glossary.md), [data-model](domain/data-model.md), [business-rules](domain/business-rules.md) |
| `design/` | UX/UI principles, flows, component inventory, a11y | [principles](design/principles.md), [ux-flows](design/ux-flows.md), [components](design/components.md), [accessibility](design/accessibility.md), [reference-app](design/reference-app.md) |
| `engineering/` | How we work: setup, workflow, testing, release, security | [setup](engineering/setup.md), [workflow](engineering/workflow.md), [testing-strategy](engineering/testing-strategy.md), [release-process](engineering/release-process.md), [security-privacy](engineering/security-privacy.md), [environments](engineering/environments.md), [usage-report-format](engineering/usage-report-format.md), [crash-report-format](engineering/crash-report-format.md), [store-privacy-answers](engineering/store-privacy-answers.md), [usage-api-threat-model](engineering/usage-api-threat-model.md) |
| `adr/` | Architecture Decision Records — every significant decision and its justification | [index](adr/README.md) |
| `issues/` | Problems we hit, root cause, fix, prevention | [index](issues/README.md) |
| `qa/` | Manual test checklists | [index](qa/README.md) |
| `portfolio/` | What this project demonstrates (CV) | [skills-showcase](portfolio/skills-showcase.md) |

## Where does X go?
| I have… | Put it in |
|---|---|
| A new feature idea / requirement | `product/features/F-xxx-name.md` (from template) + roadmap |
| A new term ("cadence", "circle") | `domain/glossary.md` |
| A new entity/field | `domain/data-model.md` **and** `shared/db/schema.sql` |
| A rule ("overdue when…") | `domain/business-rules.md` with an ID `BR-<AREA>-NN` |
| A choice between options (library, pattern, process) | new ADR in `adr/` |
| A bug/tooling problem worth remembering | `issues/ISSUE-xxx-name.md` |
| A Flutter coding convention | `apps/flutter/docs/conventions.md` |
| A package we adopt | ADR (if significant) + `apps/flutter/docs/tech-stack.md` |

## Conventions
- IDs are stable and never reused: `F-001`, `BR-GOAL-01`, `ADR-0007`, `ISSUE-003`.
- Docs say *what is true now*. History lives in git and ADRs (superseded ADRs are kept, marked `Superseded by`).
- Keep docs short; link rather than duplicate.
