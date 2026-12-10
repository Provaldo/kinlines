# ADR-0025 — Usage API: TypeScript, Wrangler and Vitest

- **Status:** Accepted
- **Date:** 2026-12-10
- **Deciders:** Owner
- **Scope:** Service (`services/usage-api/`)

## Context
ADR-0024 puts the usage API on a Cloudflare Worker + D1. The repo had no server code, so it needs a language, a
way to run and deploy it, and a test runner. The threat model (T16) asks for no runtime dependencies beyond
Cloudflare's own, a lockfile and pinned versions.

## Options considered
1. **TypeScript, Wrangler, Vitest in plain Node**: Workers' first language; Wrangler is Cloudflare's own CLI
   (local Worker and D1, migrations, deploy); Vitest runs the logic in Node 22, which has the same Web APIs
   (`fetch` types, WebCrypto). D1 sits behind a small `Store` interface, faked in tests; a smoke script checks the
   real Worker and D1 locally. Four dev-only packages, nothing bundled into the Worker.
2. **Plus `@cloudflare/vitest-pool-workers`**: tests run inside the Workers runtime with a real D1. Closer to
   production, but one more package and slower tests; the smoke script covers the same wiring.
3. **Plain JavaScript, no type-check**: fewer tools, but the validation code is exactly where types catch mistakes.

## Decision
**Option 1.** Dev dependencies, pinned exactly, each released at least two weeks before it is added:
`wrangler` 4.168.0, `typescript` 7.0.2, `vitest` 5.1.2, `@cloudflare/workers-types` 5.20261125.1. `ws` is pinned
to 8.23.0 through `overrides` (Wrangler's local server; fixes GHSA-37g9-w4hg-h9qr). Runtime dependencies: none.
CI runs `npm ci`, the type-check, the tests and `npm audit` on every pull request.

## Consequences
- Positive: the deployed Worker is our code only (14 KB); every rule has a test; nothing needs a Cloudflare login
  to develop or test.
- Negative / trade-offs: tests run in Node, not the Workers runtime; the smoke script and a check after each deploy
  cover the difference.
- Follow-ups: Dependabot for `services/usage-api` (npm, weekly); deploy from CI with a scoped API token when the
  owner has created the Cloudflare account.
