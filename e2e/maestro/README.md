# E2E flows (Maestro)

Black-box YAML flows that drive the installed app, independent of the framework (ADR-0004, ADR-0011).
Elements are selected by the test ids in `docs/design/components.md`, so a React Native port can reuse these flows.

- One flow per user journey/feature: `F-001-add-person.yaml`, …
- Run: `maestro test e2e/maestro/` against a running emulator with the `dev` flavor installed.
- Flows start from a clean state (`clearState: true`) and use fake data only.
  A clean state starts the onboarding tour (F-014): follow `launchApp` with `runFlow: subflows/skip_tour.yaml`.
- `subflows/` holds shared steps, not flows of their own.
