# ADR-0006 — Private GitHub repository + GitHub Actions CI

- **Status:** Accepted
- **Date:** 2026-11-23
- **Deciders:** Owner
- **Scope:** Process

## Decision
Private GitHub repo. It can be made public for the CV later, but first check that no secrets or personal data
were ever committed. GitHub Actions on Linux runs analyze, format check, tests + coverage and an Android build on
every PR and on pushes to `main`. `main` is protected: PRs need green CI.

## Consequences
- The free quota (2,000 min/month for private repos) is enough for Linux jobs. iOS goes to Codemagic (ADR-0005).
