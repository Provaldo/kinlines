---
description: Draft a new feature spec (F-xxx) from the template and register it
argument-hint: <feature name or roadmap ID>
---
Create a feature spec for: $ARGUMENTS

1. Read `docs/product/roadmap.md`, `docs/product/features/README.md`, `docs/domain/*` and `docs/adr/README.md`.
2. Use the reserved ID from the roadmap (or the next free F-xxx), copy `docs/product/features/_template.md` to `F-xxx-short-name.md`.
3. Fill it in: user story, scope in/out, UX flow, data touched, business rules (add new BR-* as Draft in `business-rules.md`), testable acceptance criteria, test plan.
4. List open questions and **ask the user** to resolve them. Don't invent product decisions.
5. Add the row to `docs/product/features/README.md` with status Draft. Don't write code.
