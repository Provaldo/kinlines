---
description: Run the Definition-of-Done checks before calling work finished
---
Verify the current work against the Definition of Done in `docs/engineering/workflow.md`:

1. In `apps/flutter`: `dart format --set-exit-if-changed lib test tool widgetbook/lib`, `dart run tool/generate_tokens.dart --check`, `flutter analyze`, `dart run tool/check_rules.dart`, `flutter test --coverage`, and `flutter analyze` in `widgetbook/`. Report the real output.
2. Review the diff for what the rule script can't see: hard-coded strings outside `Text(`, missing test ids / semantics labels, missing `expectMeetsA11yGuidelines` in new widget tests.
3. Check the docs: did the change alter behavior, data model, packages or decisions? If so, confirm the matching doc was updated (spec, data-model + schema.sql, tech-stack, ADR, issues).
4. Summarize: passed / failed items, and what remains.
