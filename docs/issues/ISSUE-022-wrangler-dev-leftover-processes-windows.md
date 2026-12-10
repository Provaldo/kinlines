# ISSUE-022 — `wrangler dev` hangs after "Ready" on Windows (leftover processes)

- **Date:** 2026-12-10
- **Area:** tooling / usage-api (Wrangler 4.168.0, Windows 11)
- **Status:** Resolved (workaround)

## Symptom
After the first local run of the usage API, every new `wrangler dev` printed "Ready on http://127.0.0.1:8787" but
no request was ever answered (curl timed out, HTTP 000). `wrangler d1 execute --local` sometimes hung too. It
looked like `--test-scheduled` was to blame; it wasn't.

## Root cause
Stopping `wrangler dev` (or a `timeout` around `npx wrangler …`) from a script killed only the top process. Its
`node.exe` children and `workerd.exe` kept running (about 20 after a few tries), holding port 8787 and the local
D1 file, so the new server never got the requests.

## Fix
Stop the leftovers, then start again:
```
Get-CimInstance Win32_Process | Where-Object { $_.Name -eq 'workerd.exe' -or ($_.Name -eq 'node.exe' -and $_.CommandLine -match 'wrangler') } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
```

## Prevention
Before starting `wrangler dev`, check nothing is left from a previous run; stop it with Ctrl+C in a terminal
rather than killing the parent from a script. Noted in `services/usage-api/README.md`.
