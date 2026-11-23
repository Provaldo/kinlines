# ISSUE-001 — CRLF/LF line-ending warnings on Windows

- **Date:** 2026-11-23
- **Area:** tooling
- **Status:** Resolved

## Symptom
On the first commit, git printed `warning: in the working copy of '<file>', LF will be replaced by CRLF the next time Git touches it` for every file.

## Root cause
Git for Windows defaults to `core.autocrlf=true`, which converts files to CRLF on checkout. CI runs on Linux with LF.
Mixed endings cause noisy diffs, `dart format --set-exit-if-changed` failures, and broken shell scripts.

## Fix
Added `.gitattributes` with `* text=auto eol=lf` (CRLF only for `.bat/.cmd/.ps1`) and explicit `binary` for images and fonts.

## Prevention
`.gitattributes` is committed at the repo root. Editors should keep LF (VS Code: `"files.eol": "\n"`, to be added in `.vscode/settings.json` with the Flutter scaffold).
