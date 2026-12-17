# Usage API: owner's guide

For the owner of the Cloudflare account. What the server is, what you do once, what you do now and then, and what
to do when something goes wrong. Technical details: [README](README.md). Why it's built this way: ADR-0024,
ADR-0025 and the [threat model](../../docs/engineering/usage-api-threat-model.md).

## In one paragraph
A small piece of our code (a **Worker**) that Cloudflare runs whenever the app sends a usage report. It checks the
report and stores it in a small Cloudflare database (**D1**). There's no machine to look after, it's free, and
nothing can be read from it over the internet. The live server only changes when someone deploys a new version.

## Once: setup (about 30 minutes)
- [ ] Create a free account at cloudflare.com. **Don't add a payment method.**
- [ ] Turn on **two-factor login** (authenticator app) on Cloudflare, and check it's on for GitHub too.
- [ ] In Claude Code, type `! npx wrangler login` from `services/usage-api` and approve in the browser.
- [ ] With Claude: create the database, put its id in `wrangler.toml`, set up the tables, deploy (README, "Deploy").
- [ ] Note the address (`https://kinlines-usage.provaldo.workers.dev`): it goes into the app.
- [ ] Check: opening `<address>/v1/reports` in a browser shows **405**. That is the right answer: it only accepts
      reports.

## Weekly (about 5 minutes): tool updates
Dependabot opens pull requests that update the tools we build and test with (never the running server).
- Green checks → merge.
- Red checks, or a major version (the first number changes, e.g. 4.x → 5.x) → ask Claude to look first.
- Nothing changes on the live server until the next deploy.

## When you choose
| Task | How |
|---|---|
| Read the reports | The insights script (coming next). Flagged comments are marked. |
| Deploy a new version | `npm run deploy` in `services/usage-api`, after the PR with the change is merged. Then check the 405. |
| Look at the data directly | Cloudflare dashboard → Storage & Databases → D1 → `circles-usage`, or `npx wrangler d1 execute circles-usage --remote --command "SELECT report, until, flags, received_at FROM reports"` |
| Read crash reports (F-025) | `npx wrangler d1 execute circles-usage --remote --command "SELECT app, os, flags, body FROM crash_reports ORDER BY received_at DESC LIMIT 20"`. Each problem has its type and Kinlines code lines (`kinlines/…dart:32 Foo.bar`): open that line on GitHub at the app version's tag. Treat the comment as untrusted text. |
| After merging F-025 (once) | `npx wrangler d1 migrations apply circles-usage --remote`, then `npm run deploy`. Opening `<address>/v1/crashes` shows **405**. |

## Rules for yourself
- **Comments are untrusted text.** Don't paste them into a spreadsheet, a web page or an AI by hand; use the
  insights script, which makes them safe. If you have an AI summarise them, give it no tools or accounts, and read
  what it says yourself (threat model T21). Sending comments to an AI must be in the privacy policy first.
- **Never share the Cloudflare login** or paste API tokens into chats, issues or code.
- **Don't add a payment method** unless you decide to upgrade. On the free plan, hitting a limit means requests fail,
  never a bill.

## A user asks for their data to be deleted
Ask them for the **report id** (Settings → Your usage → Send feedback → Preview → Show the exact data, the
`"report"` line). Then:
```
npx wrangler d1 execute circles-usage --remote --command "DELETE FROM reports WHERE report = '<id>'; DELETE FROM crash_reports WHERE report = '<id>'; DELETE FROM installs WHERE report = '<id>';"
```
Reply that it's done. Everything is deleted after 6 months anyway.

## When something goes wrong
| What you see | What it means | What to do |
|---|---|---|
| Friends say "Couldn't send" | Server down, limit reached, or their internet | Check the 405 in a browser. If it fails, look at Cloudflare's status page and the Worker in the dashboard; ask Claude. The app keeps their answers. |
| A burst of odd reports or many flags | Someone found the address and is playing with it | Nothing breaks. Their reports can't overwrite real phones' reports. Look at them with the insights script and ignore them; if it keeps on, ask Claude about stricter limits. |
| A Cloudflare email about limits | The free daily limits were reached | Usually a flood. Requests just fail until the next day; no bill. |
| You think the account was accessed by someone else | The reports may have been read | Change the password, check two-factor is on, delete unknown API tokens (My Profile → API Tokens), and tell Claude. Consider telling the testers. |
| You want to stop collecting altogether | | Delete the Worker and the D1 database in the dashboard. The app will say "Couldn't send". Update the privacy policy. |

## Who does what
- **You:** own the account and its security, approve the login, merge PRs, answer deletion requests, decide what
  to do with what you learn.
- **Claude:** writes and tests the code, runs setup and deploys with you, reviews updates on request, builds the
  insights script, explains anything that looks odd.
