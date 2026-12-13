# Shared, framework-agnostic assets

| Folder | Contents | Consumed by |
|---|---|---|
| `design-tokens/` | `tokens.json` (W3C design-tokens format): color (dark + light), circle accents, status, gradient, typography, spacing, radius, sizes, motion. | Flutter: generator → `lib/core/design_system/tokens/*.g.dart` |
| `db/` | `schema.sql`: canonical relational schema matching `docs/domain/data-model.md`. Written at M1 start. | drift tables mirror it |
| `brand/` | The Kinlines mark and app icons: `generate.mjs` makes the SVGs and every Android/iOS icon PNG. | Android `mipmap-*`, iOS `AppIcon.appiconset` |
| `i18n/` | Source strings (English first, Greek next), ARB format | Flutter gen-l10n |

Rule: change here first, then regenerate or port to the implementation(s).
