---
description: Run the Definition-of-Done checks before calling work finished
---
Verify the current work against the Definition of Done in `docs/engineering/workflow.md`:

1. In `apps/flutter`: `dart format --set-exit-if-changed .`, `flutter analyze`, `flutter test --coverage`. Report the real output.
2. Grep the changed Dart files for violations: `Color(0x`, `DateTime.now()` outside `core/utils/clock`, hard-coded user-facing strings in widgets, `print(`.
3. Check the docs: did the change alter behavior, data model, packages or decisions? If so, confirm the matching doc was updated (spec, data-model + schema.sql, tech-stack, ADR, issues).
4. Summarize: passed / failed items, and what remains.
