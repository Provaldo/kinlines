# Kinlines usage API

Receives the F-017 usage reports and the F-025 crash reports the app sends when the user taps **Send** (ADR-0024,
ADR-0028). A Cloudflare Worker with a D1 database, on the free plan. **Write-only**: two endpoints,
`POST /v1/reports` and `POST /v1/crashes`; nothing can be read back over HTTP.

- What a request looks like, the checks and the answers: [usage-report-format](../../docs/engineering/usage-report-format.md),
  [crash-report-format](../../docs/engineering/crash-report-format.md)
- Why it is built this way: [usage-api-threat-model](../../docs/engineering/usage-api-threat-model.md), ADR-0024, ADR-0025
- For the account owner (setup, upkeep, what to do when): [OWNER-GUIDE](OWNER-GUIDE.md)

## Layout
| Path | What |
|---|---|
| `src/handler.ts` | The request, cheapest checks first: path, limiter, headers, size, JSON, format, signature, first-use key, daily cap, store |
| `src/validate.ts` | Usage report formats 1 and 2 (F-026 `prefs`), refuse never repair (T5) |
| `src/crashes.ts` | Crash report format 1 (T22) |
| `src/comment.ts` | Comment cleaning and flags (T19, T21) |
| `src/signature.ts` | ECDSA P-256 signatures from the phones (DER) |
| `src/store.ts` | D1 queries, parameterised; retention |
| `src/config.ts` | Limits |
| `migrations/` | D1 schema. No IP column, ever |
| `test/` | Vitest, one test per rule; `helpers.ts` signs like the phone |
| `scripts/smoke.mjs` | End-to-end check against the local Worker |

## Commands
```
npm ci
npm run check          # type-check + tests
npm run db:local       # create / migrate the local database (.wrangler/, git-ignored)
npm run dev            # local Worker on http://127.0.0.1:8787 (no Cloudflare login needed)
npm run smoke          # in another terminal, while dev runs: 201, 201, 401, 429
```
Windows: stopping `wrangler dev` from a script can leave `workerd.exe` / `node.exe` behind, which keep the port and
the local database and make the next run hang after "Ready" (ISSUE-022). Stop them before starting again.

## Deploy (owner, once)
1. Cloudflare account with **two-factor login** on (T17).
2. `npx wrangler login`
3. `npx wrangler d1 create circles-usage --jurisdiction eu` (data stays in the EU; can't be changed later) → put the printed `database_id` in `wrangler.toml`.
4. `npx wrangler d1 migrations apply circles-usage --remote`
5. `npm run deploy` → note the `https://kinlines-usage.provaldo.workers.dev` address; it goes into the app.
6. Check: `curl -i https://…/v1/reports` answers `405`.

Later deploys from CI use a Cloudflare API token limited to this Worker and D1, stored as a GitHub secret (T17).

## What is stored
`installs`: report id → public key (first use). `reports`: one row per report id and day, the report as received
with the comment cleaned, the comment's flags, when it arrived. `crash_reports`: one row per send, the same way
(at most 5 per install per day). No IP, no headers, no logs of bodies. A daily job deletes usage and crash reports
older than 6 months, and installs older than that with neither left.

## Reading the data
`npx wrangler d1 execute circles-usage --remote --command "SELECT …"` or the D1 console. The insights tool
(threat model Q5) is [Provaldo/kinlines-insights](https://github.com/Provaldo/kinlines-insights). Treat every comment as untrusted text (T19, T21).
