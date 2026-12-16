# Release process

## Versioning
SemVer `MAJOR.MINOR.PATCH+BUILD`. The build number is set by CI. Conventional Commits drive the CHANGELOG
(release-please or a similar tool, decided by ADR when we reach M9).

## Environments / flavors
See `environments.md`. Only the `prod` flavor goes to the stores.

## Pipelines
| Trigger | GitHub Actions (Linux) | Codemagic (macOS) |
|---|---|---|
| PR | format, analyze, tests, coverage, Android debug build | — |
| merge to `main` | same + Android release build (artifact) | iOS build → TestFlight (internal), optional |
| tag `vX.Y.Z` | Android AAB → Play Console **internal** track | iOS → TestFlight → App Store review (manual promote) |

## iOS on Codemagic
Pipelines live in `/codemagic.yaml` (ADR-0005).

| Workflow | Needs | What it does |
|---|---|---|
| `ios-compile` | a Codemagic account with the repo connected | Unsigned debug build of the dev entry point, **started by hand** (Start new build → `main`) when a change touches native iOS code and before each TestFlight upload. Proves the Swift glue, plugins and the SQLCipher hook compile. First green run: 2026-11-25. Codemagic reports the result to GitHub (GitHub App). |
| `ios-testflight` (to add) | Apple Developer Program + App Store Connect API key in Codemagic, bundle ID decided (environments.md) | Signed build → TestFlight → the owner's iPhone. |

One-time setup (owner): sign up at codemagic.io with GitHub → add the `Provaldo/kinlines` repository (named `circles` until 2026-12-15) (grant the
Codemagic GitHub App access to it) → Codemagic finds `codemagic.yaml` → **Start new build** → workflow
`ios-compile`, branch `main`. Free plan: 500 macOS M2 minutes a month; one compile build takes roughly 10–20.
To let Claude start builds and read logs, create an API token (Codemagic → Teams / User settings →
Integrations → Codemagic API) and give it to the session as the environment variable `CM_API_TOKEN` (never commit it).

## Promotion
Internal (owner) → Closed testing (friends; Google Play requires 12 testers for 14 days for new personal accounts) →
Production with a staged rollout (10% → 50% → 100%).

## Store readiness checklist (M9)
- [ ] Privacy policy URL (hosted page) and in-app link
- [ ] Google Play Data Safety form; Apple privacy "nutrition labels"
- [ ] Permission rationales (contacts, notifications) in-app and in the iOS `Info.plist` strings
- [ ] Screenshots (phone, light/dark), feature graphic, icon, store copy
- [ ] Data export + delete-all-data available
- [ ] Release signing keys stored securely (never in git); Play App Signing enabled
- [ ] Crash reporting configured (opt-in, no PII): ADR-0028 / F-025, on-device log sent by the user (owner, 2026-12-16)
