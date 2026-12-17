# Issues log

Problems worth remembering: bugs with non-obvious causes, tooling/setup traps, platform quirks.
Create from [`_template.md`](_template.md) (or `/log-issue`). Claude checks this log when it hits an error.

| ID | Title | Area | Status |
|---|---|---|---|
| [ISSUE-001](ISSUE-001-line-endings-on-windows.md) | CRLF/LF line-ending warnings on Windows | tooling | Resolved |
| [ISSUE-002](ISSUE-002-ndk-not-installed-by-gradle.md) | Gradle can't auto-install the Android NDK | build | Workaround |
| [ISSUE-003](ISSUE-003-emulator-low-memory-and-vm-service.md) | App killed on emulator / VM service won't attach (low RAM) | android | Workaround |
| [ISSUE-004](ISSUE-004-material-ui-type-split.md) | material_ui vs flutter/material types (theme + translations) | ui / l10n | Resolved |
| [ISSUE-005](ISSUE-005-widgetbook-generator-telemetry.md) | widgetbook_generator sends telemetry at build time | tooling / privacy | Resolved |
| [ISSUE-006](ISSUE-006-compile-sdk-37-for-notifications.md) | flutter_local_notifications needs compileSdk 37 | android | Resolved |
| [ISSUE-007](ISSUE-007-section-header-overflow-at-200-percent.md) | Section headers overflow at 200% text on a phone | ui / a11y | Resolved |
| [ISSUE-008](ISSUE-008-riverpod-read-future-of-paused-provider.md) | `ref.read(provider.future)` hangs when nothing listens (Riverpod 3) | state | Resolved |
| [ISSUE-009](ISSUE-009-flutter-deep-linking-routes-opened-files.md) | Opening a file showed "Page Not Found" (Flutter deep linking) | android / ios | Resolved |
| [ISSUE-010](ISSUE-010-form-replaced-by-spinner-on-reload.md) | "Save plan" saved but the screen stayed open (spinner on reload) | flutter / riverpod | Resolved |
| [ISSUE-011](ISSUE-011-log-prompt-lost-on-quick-return.md) | "Log this?" lost when Viber was already running (short resume) | android / lifecycle | Resolved |
| [ISSUE-012](ISSUE-012-search-misses-names-with-symbols.md) | Search missed names starting with a symbol ("'Αλέξανδρος") | search / database | Resolved |
| [ISSUE-013](ISSUE-013-lock-screen-shows-reminder-text.md) | Lock screen showed reminder text with a name (Samsung) | notifications / privacy | Resolved |
| [ISSUE-014](ISSUE-014-sheet-buttons-under-navigation-bar.md) | Save in bottom sheets under the navigation buttons | ui / android | Resolved |
| [ISSUE-015](ISSUE-015-tooltips-spoken-in-phone-language.md) | TalkBack read icon buttons in the phone's language, not the app's | ui / a11y | Resolved |
| [ISSUE-016](ISSUE-016-short-dates-read-literally.md) | TalkBack read short dates literally ("Sun 6") | ui / a11y | Resolved |
| [ISSUE-017](ISSUE-017-merge-intermittently-failed.md) | Merge sometimes said "The backup couldn't be restored" (schema left attached) | db / backup | Resolved |
| [ISSUE-018](ISSUE-018-restored-message-shown-twice.md) | "Restored…" shown twice after a merge (snackbar during the pop) | ui / flutter | Resolved |
| [ISSUE-019](ISSUE-019-people-red-screen-after-circle-off.md) | People tab red screen "Bad state: No element" after turning its selected circle off | ui / flutter | Resolved |
| [ISSUE-020](ISSUE-020-talkback-announces-state-of-new-nodes.md) | TalkBack said "collapsed" after opening Given gifts (Flutter reports new nodes as changed) | ui / a11y / flutter | Open |
| [ISSUE-021](ISSUE-021-emulator-network-for-traffic-checks.md) | Emulator network checks: DNS drops out (WARP), `-tcpdump` misses app traffic, low-memory kills | tooling / emulator | Resolved |
| [ISSUE-022](ISSUE-022-wrangler-dev-leftover-processes-windows.md) | `wrangler dev` hangs after "Ready" on Windows: leftover `workerd` / `node` processes hold the port and local D1 | tooling / usage-api | Resolved |
| [ISSUE-023](ISSUE-023-ensure-visible-scrolls-the-tab-pager.md) | "Reveal this widget" (`ensureVisible`, caret, screen reader) scrolled the tab pager and switched tabs | ui / flutter | Resolved |
| [ISSUE-024](ISSUE-024-android-auto-backup-copies-encrypted-db.md) | Android Auto Backup could copy the encrypted database to a new phone without its key | android / db / security | Resolved |
