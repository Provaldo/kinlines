# Shared, framework-agnostic assets

| Folder | Contents | Consumed by |
|---|---|---|
| `design-tokens/` | `tokens.json` (W3C design-tokens format): color, typography, spacing, radius, elevation, motion. Filled after the reference-app analysis. | Flutter: generator → `lib/core/design_system/tokens/*.g.dart` |
| `db/` | `schema.sql`: canonical relational schema matching `docs/domain/data-model.md`. Written at M1 start. | drift tables mirror it |
| `i18n/` | Source strings (English first, Greek next), ARB format | Flutter gen-l10n |

Rule: change here first, then regenerate or port to the implementation(s).
