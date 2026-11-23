# ADR-0001 — Record architecture decisions

- **Status:** Accepted
- **Date:** 2026-11-23
- **Deciders:** Owner
- **Scope:** Process

## Context
Development is mostly AI-assisted (Claude). Without written decisions an AI agent (or a future human) re-decides
things, introduces a second way to do the same thing, or can't tell why something is the way it is.

## Decision
Every significant decision (framework, package, pattern, process, data, security) is recorded as an ADR in
`docs/adr/` using the MADR-style template `0000-template.md`. ADRs are immutable once Accepted; changes create a new
ADR that supersedes the old one. `CLAUDE.md` requires an ADR before introducing new patterns or packages.

## Consequences
- Decisions are traceable and explainable (also useful in interviews).
- Small overhead per decision. Keep ADRs short (½ page).
