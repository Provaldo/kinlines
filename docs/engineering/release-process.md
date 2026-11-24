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
- [ ] Crash reporting configured (opt-in, no PII)
