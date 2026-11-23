# Environments (flavors)

| Flavor | App ID | Name on device | Purpose |
|---|---|---|---|
| `dev` | `app.circles.dev` (placeholder) | Circles Dev | Development, seeded fake data, debug tools |
| `prod` | `app.circles` (placeholder) | Circles | Store builds and the owner's real personal data |

- Separate app IDs → both can be installed side by side; **real personal data never lives in the dev app**.
- Fake seed data is generated (never real people).
- The final app ID / bundle ID is decided with the app name before the first store upload (cannot change afterwards).
