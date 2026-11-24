# ISSUE-009 - Opening a file with Circles showed "Page Not Found"

- **Date:** 2026-11-24
- **Area:** android / ios / routing
- **Status:** Resolved

## Symptom
Opening a `.vcf` with Circles (Android "Open with") showed go_router's error page:
`GoException: no routes for location: content://media/external/file/37`. Widget tests passed: they fake the incoming
file and never go through Android's intent.

## Root cause
Flutter's built-in deep linking is on by default. It passes the launching intent's data URI (here the file's
`content://` URI) to the router as the initial route. Circles has no deep links; files are read by `MainActivity`
(`app.circles/incoming`, ADR-0019).

## Fix
`flutter_deeplinking_enabled = false` (Android manifest, activity meta-data) and `FlutterDeepLinkingEnabled = false`
(iOS Info.plist, where opened files arrive as URLs too). F-015 part 2 PR.

## Prevention
Any new intent filter or document type is checked on a device (docs/qa); if deep links are ever wanted, they need an
ADR and must ignore `content://` / `file://` URIs.
