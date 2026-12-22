# Component inventory

Framework-agnostic spec of the design system. Each implementation builds exactly these components, with the same
names and the same **test identifiers** (used by widget tests and Maestro). Add a component here before building it.

| Component | Purpose | Variants / states | Test id pattern | Status |
|---|---|---|---|---|
| `AppButton` | Primary/secondary/text actions | primary, secondary, text, destructive, destructiveText (error-colored text, F-013); loading, disabled | `btn-<action>` | ✅ |
| `AppTextField` | Text input | single/multi-line, error, disabled | `field-<name>` | ✅ |
| `AppSearchField` | Search / filter-as-you-type box: 300 ms debounce, search key searches at once, ✕ clears (owner, 2026-12-13) | empty, with text (✕ shown) | `field-<name>`, clear `field-<name>-clear` | ✅ |
| `AppPasswordField` | `AppTextField`'s password variant: hidden text, show / hide button, no suggestions (F-013) | hidden, shown, error | `field-<name>`, toggle `field-<name>-toggle` | ✅ |
| `PersonAvatar` | Photo or initials with circle color ring, optional status dot (always paired with text) | sizes S/M/L | `avatar-<personId>` | ✅ |
| `PersonTile` | Person row in lists | with status chip, last-contacted | `person-<personId>` | ✅ |
| `CircleChip` | Circle label / filter | selected, unselected | `circle-<circleId>` | ✅ |
| `StatusBadge` | OnTrack / DueSoon / Due / Overdue: color + icon + text | 4 states | `status-<state>` (`on-track`, `due-soon`, `due`, `overdue`) | ✅ |
| `FactCard` | A fact by type; sensitive ones collapsed until tapped | normal, pinned, sensitive | `fact-<factId>` | ✅ |
| `InteractionItem` | Timeline bubble: mine on the right, theirs on the left, with a "who reached out" label | mine, theirs, unknown; notes / no notes | `interaction-<id>` | ✅ |
| `QuickActionBar` | Round 48 dp buttons with a text label under each (Call, SMS, Email, chat apps), scrolls sideways | only available actions are passed in | `qa-<kind>` | ✅ |
| `QrCode` | A QR code, always dark on light in both themes, with a quiet zone; `fits()` checks BR-CARD-05 | — | `qr-<name>` | ✅ |
| `PinPad` / `PinDots` | PIN keys 1–9, delete · 0 · OK, in 72 dp circles; dots for entered digits (at least 4, shake on error unless animations are off) | enabled, disabled (wait); OK disabled | `<testId>-<digit>`, `-delete`, `-ok`; dots `<testId>` | ✅ |
| `EmptyState` | Illustration + message + CTA | — | `empty-<screen>` | ✅ |
| `AppCard` | Surface container; selectable option card with accent outline | plain, tappable, selected | `card-<name>` | ✅ |
| `AppFilterChip` | Neutral single-select filter (All, Favorites, Archived) | selected, unselected, icon | `filter-<name>` | ✅ |
| `SectionHeader` | Grouping headers | with action | — | ✅ |
| `ReportPreviewSheet` | "Before you send": notes, an optional summary and comment, the exact data (collapsed), Send / Cancel; stays open while sending and says when it couldn't (usage F-017, crash reports F-025; BR-USAGE-03, BR-CRASH-03) | with / without summary, with / without comment; sending, not sent | `sheet-<id>-preview`, `<id>-preview-text`, `field-<id>-comment`, `<id>-preview-data` (`<id>-preview-json`), `<id>-not-sent`, `btn-<id>-send`, `btn-<id>-send-cancel` | ✅ |
| `FileReadySheet` | "Your … is ready" bottom sheet: Save to device · Share (· Cancel), for files the app made (backups F-013, exports F-023; ADR-0021) | with / without Cancel | `sheet-<id>-ready`, `btn-<id>-save`, `btn-<id>-share`, `btn-<id>-cancel` | ✅ |
| `LetterBar` | A–Z bar on the right of a people list (BR-PERSON-09): tap or drag; the letter shows big next to the finger (`AppSizes.letterBubble`); one "Jump to letter" screen-reader control. Width `AppSizes.letterBar`. Used through `LetteredListView` (People, person picker) | idle, dragging | `letter-bar`, `letter-bar-bubble` | ✅ |

Screens use stable ids too: `screen-reach-out`, `screen-people`, `screen-person-<id>`, `screen-settings`.
The tabs' pager (F-024) is `swipe-tabs`.

Contact methods (F-010): person page `contact-<methodId>`, `btn-add-contact`; person form rows by position
`contact-row-<i>`, `field-contact-<i>`, `field-contact-label-<i>` (Other), `contact-label-<i>` → `label-option-<label>`,
`contact-primary-<i>`, `btn-remove-contact-<i>`; `btn-add-phone`, `btn-add-email`, `btn-add-app` → `app-option-<kind>`.

Import (F-010): `screen-import-contacts`, `menu-import-contacts` (People +), `empty-contacts-explainer` →
`btn-allow-contacts`, `empty-contacts-blocked` → `btn-open-settings`, `field-import-search`, `import-contact-<phoneId>`,
`import-circle` → `import-circle-<circleId>`, `btn-import`, `empty-contacts`, `empty-import-search`; Add person form
`btn-import-from-phone`; person menu `menu-update-from-phone`. Settings: `settings-phone-region` →
`screen-phone-region`, `region-auto`, `region-<ISO>` (ADR-0018). Settings: `settings-language` →
`screen-language`, `language-system`, `language-<code>` (ADR-0014). Settings: `settings-appearance` →
`screen-appearance`, `appearance-mode-system|light|dark`, `color-theme-<id>` (F-026).

Quick actions (F-011): person page `qa-<kind>` (`call`, `sms`, `email`, `whatsapp`, `viber`, `signal`, `telegram`,
`instagram`, `messenger`, `facebook`, `linkedin`); Reach out card `qa-<kind>-<personId>`, ⋮ `reach-out-menu-<personId>` → `btn-reach-out-more-<personId>` (polish #29);
`sheet-quick-actions` (long-press on a People row / More) with `qa-<kind>` rows and `btn-qa-add-contact`;
`sheet-log-this` with `btn-log-this`, `btn-log-this-edit`, `btn-log-this-not-now`.

Contact exchange (F-015): Settings `settings-my-cards` > `screen-my-cards` (`card-<cardId>`, `btn-add-card`,
`empty-cards` / `btn-empty-add-card`); `screen-card` (`qr-card` or `card-qr-too-big`, `btn-share-card`,
`btn-card-menu` > `menu-card-default`, `menu-card-delete`); `screen-card-form` (`field-card-label`, `-first`, `-last`,
`-title`, `-company`, `-note`, contact rows as F-010, `btn-save-card`); People "+" `menu-share-my-card`; person menu
`menu-share-contact` > `screen-share-contact` (`share-method-<methodId>`, `btn-share-qr`, `btn-share-sheet`, confirm
`btn-share-confirm` / `btn-share-cancel`); person form `field-met-where`, `btn-met-on`, `btn-clear-met-on`; person page
`person-met`.
Receiving (F-015 part 2): People "+" `menu-scan-card` > `screen-scan-card` (`empty-camera-explainer` > `btn-start-camera`,
`empty-camera-denied` > `btn-open-settings`, `scan-status`); `screen-received-card` (`received-pick-<i>` for several
cards, `card-received-match` > `btn-received-update`, `received-method-<i>`, `received-circle-<circleId>`,
`field-received-met-where`, `btn-received-met-on`, `switch-received-follow-up`, `btn-received-add`).

App lock (F-012): Settings `settings-security` > `screen-security` (`switch-app-lock`, `method-biometric`,
`method-pin`, `security-biometric-fallback`, `security-lock-after` > `timeout-<seconds>`, `security-change-pin`,
`switch-hide-recents`; after setting a PIN `choose-method-biometric` / `choose-method-pin`); `screen-set-pin`
(`btn-close`); `screen-lock` (`btn-unlock-biometrics`, `btn-forgot-pin`); `screen-confirm-identity` (`btn-close`);
PIN screens use `pin-<digit>`, `pin-delete`, `pin-ok`, `pin-dots`.

Weekly planning (F-016, moved to Upcoming by F-021): Reach out's planning-day nudge `reach-out-plan-nudge`
(`btn-plan-nudge-open`, `btn-plan-nudge-dismiss`); Upcoming `btn-upcoming-plan` (pinned above both views); planned
reconnects are edited from Upcoming rows (⋮ `upcoming-edit-<followUpId>`); `screen-weekly-plan`
(`section-plan-carry` with `plan-carry-<followUpId>`, `btn-plan-move-<followUpId>`, `btn-plan-let-go-<followUpId>`,
`btn-plan-undo-<followUpId>`; `plan-connected` > `plan-connected-<personId>`; `section-plan-suggestions` with
`plan-suggestion-<personId>`; `field-plan-search` > `plan-search-<personId>`; `section-plan-week` with
`plan-choice-<personId>`, `plan-day-<personId>-<isoWeekday>`, `plan-time-<personId>`, `plan-time-clear-<personId>`,
`field-plan-note-<personId>`, `btn-plan-remove-<personId>`; `btn-save-weekly-plan`). Follow-up sheet
`follow-up-time`, `follow-up-time-clear`. Settings → Reminders `switch-weekly-plan`, `weekly-plan-day` >
`weekly-plan-day-<1..7>`, `weekly-plan-time`.

Backup (F-013): Settings `settings-backup` > `screen-backup` (`backup-now`, `backup-restore`, `backup-delete-all`);
`screen-backup-password` (`field-backup-password`, `field-backup-password-repeat`, `btn-create-backup`) > sheet
`sheet-backup-ready` (`btn-backup-save`, `btn-backup-share`); `dialog-backup-password` (`field-restore-password`,
`btn-restore-open`, `btn-restore-cancel`) > `screen-restore` (`btn-restore-merge`, `btn-restore-replace`; `dialog-restore-settings` with `check-restore-settings`,
`check-restore-usage`, `btn-restore-extras-cancel`, `btn-restore-go`);
`screen-confirm-replace` / `screen-confirm-delete-all` (`field-confirm-word`, `btn-confirm-action`,
`btn-confirm-cancel`, `btn-backup-first`, `btn-close`); lock screen's can't-reset dialog `btn-lock-delete-all`.

Export (F-023): `screen-backup` > `settings-export` > `screen-export` (`export-kind-<kind>` with kinds `birthdays`,
`name-days`, `dates`, `contacts`, `notes`, `interactions`; `export-notes-sensitive`; `export-circle-all`,
`export-circle-<circleId>`; `btn-export`) > sheet `sheet-export-ready` (`btn-export-save`, `btn-export-share`,
`btn-export-cancel`).

Onboarding tour (F-014): tip `tour-tip` (`btn-tour-next` — Next / Done, `btn-tour-skip`), `tour-arrow` (present
when the spotlight found its target); `dialog-tour-skip` (`btn-tour-skip-confirm`, `btn-tour-continue`); Settings
`settings-tour` opens `sheet-tour-replay` with `tour-part-<id>` (`whole`, `map`, `reach-out`, `people`, `person`,
`upcoming`, `settings`). Steps without a target (welcome, the end of the map) show the tip centred, without `tour-arrow`. The tour pages themselves are excluded from semantics, so their ids aren't visible to Maestro while
the tour runs. The spotlight is drawn over the page (`tourScrim`, ring in `primary`); the tip uses `surfaceRaised`,
at most `tourTipMaxWidth` wide, with a `tourArrow` pointing at the target.

## Bottom sheets
- Content padding at the bottom: `sheetInsets(context)` (keyboard or navigation bar, whichever is taller; ISSUE-014).
- A sheet that holds typed input asks "Discard changes?" (`askDiscardChanges`, `btn-keep-editing` / `btn-discard`)
  before closing with changes: wrap its content in `UnsavedChangesGuard(values: () => (…editable fields…))` and open
  it with `showGuardedSheet`, which keeps swipe-to-close (handle `sheet-drag-handle`) but sends the swipe through
  `PopScope` (Flutter's own swipe skips it). All editor sheets do this: log, follow-up, date, fact, circle, important
  person, circle goal, person goal, circle reminders (owner 2026-12-01).

## Settings
Each entry shows only its title, an info button `settings-<entry>-info` (opens `settings-<entry>-info-dialog` with what
the group holds and, where useful, "Now: …"; closed by `settings-<entry>-info-close`) and a chevron (polish #16).
Upcoming "+" (polish #19, moved by F-021): `btn-upcoming-add` → the person picker (`picker-<personId>`) → the reconnect
sheet, starting on the day selected on the calendar.
Reconnect sheet "Remind me": `follow-up-remind-on|off` show what they mean now; `follow-up-remind-help` below.
Reschedule (BR-FU-06, polish #12): `sheet-reschedule` with `reschedule-tomorrow|weekend|next-week|pick`; opened from the
profile card menu `follow-up-reschedule-<followUpId>`, a Reach out card's ⋮ `btn-reach-out-reschedule-<personId>` and an
Upcoming row's ⋮ `upcoming-reschedule-<followUpId>`. Pick a day → date picker → optional time picker (Skip keeps the
time). A plain list sheet (no input to lose), so not guarded.

## Upcoming (F-021)
`screen-upcoming`: app bar toggle `btn-upcoming-view` (calendar ↔ list, remembered), `btn-upcoming-plan`, FAB
`btn-upcoming-add`, the view inside `upcoming-content`. The FAB opens `sheet-upcoming-add` ("What would you like to
add?", the selected day under it): `add-reconnect`, `add-birthday`, `add-name-day`, `add-anniversary`, `add-other` →
the person picker → the reconnect or date sheet, starting on that day (F-021 change 1).
Calendar `upcoming-calendar`: pinned month header with `btn-month-today`, `btn-month-prev`, `btn-month-next`; day cells
`day-YYYY-MM-DD` (the number in a fixed `AppSizes.calendarDay` circle; one dot per item, at most 3 then "3+"; TalkBack reads "Friday, March 19: 3 reconnects, 1 birthday");
legend `upcoming-legend`; the selected day's rows `upcoming-day-list` or `upcoming-day-empty`.
Dot colours reuse the accent hues: reconnects sky, birthdays rose, name days violet, other dates amber; size
`AppSizes.calendarDot`.
Rows (`UpcomingRowCard`, list and calendar): `upcoming-<personId>-<YYYY-MM-DD>`, the same header as Reach out cards
(`PersonRowHeader`, avatar `…-avatar`), one line per item (`upcoming-<dateId>`, `upcoming-follow-up-<followUpId>`), ⋮
`upcoming-menu-<personId>-<day>` with `upcoming-reschedule-<followUpId>`, `upcoming-edit-<itemId>`,
`upcoming-remove-<followUpId>` (Undo `btn-undo`), `upcoming-open-<day>`.
Person picker `screen-person-picker`: `field-picker-search`, the People filter chips with a `picker-` prefix
(`picker-filter-all`, `picker-filter-favorites`, `picker-circle-filter-<id>`; no Archived), rows `picker-<personId>`
and the A–Z bar `letter-bar` (F-021 change 3).

## Circles: off and paused (F-020)
Settings → Circles row ⋮ `circle-menu-<id>`: `circle-pause-<id>` / `circle-resume-<id>`, `circle-off-<id>` (disabled
with "At least one circle stays on" for the last one on) / `circle-on-<id>`; confirm dialog `btn-circle-off-confirm` /
`btn-circle-off-cancel`. Off circles sit under `section-circles-off`, greyed, without a drag handle. A paused row shows
`circle-paused-<id>` (pause icon + "Paused"). Profile: `person-no-circle` when the circle is off; the goal row says
"Paused: the Friends circle is paused". People filter chip label "Friends (20) · paused".

## Circles: contact goal (F-008 change 1)
Settings → Circles row: goal line `circle-goal-<id>` ("Goal: 1 per week" / "No contact goal"); ⋮ item
`circle-goal-menu-<id>` opens the goal sheet `sheet-circle-goal`, whose switch is `switch-goal-on`. People filter
chips carry their count: "Friends (20)" (BR-PERSON-08).

## Your usage (F-017)
Settings tile `settings-privacy` opens the privacy policy in the browser (app language; a snackbar with the address if no
browser opens). M9.

Settings tile `settings-usage` → `screen-usage`: switch `switch-usage`; closed sections (`ExpansionTile`, a one-line
summary under the title) `section-usage-days` (rows `usage-week-<n>`), `section-usage-tabs`, `section-usage-features`,
`section-usage-settings` (rows `usage-item-<key>`, e.g. `usage-item-tab.people`); `btn-usage-reset` with
`btn-usage-reset-confirm` / `btn-usage-reset-cancel`. Feedback: `section-feedback` with `btn-usage-feedback` → sheet
`sheet-feedback`: per part `feedback-<part>`, a header `feedback-<part>-header` ("Reach out tab *"; opens/closes;
`feedback-<part>-done` green tick once answered, `feedback-<part>-missing` amber "!" after Preview was tried without
it) and, while open, chips `feedback-<part>-<rating>` (e.g. `feedback-reachOut-useful`; an answer closes the part,
the chosen one tapped again clears it); the comment folded in `feedback-comment-toggle` (`field-feedback-comment`);
`btn-feedback-next` (always enabled: with parts missing it shows `feedback-missing` and the "!" marks; nothing
scrolls); parts slide open / closed, `btn-feedback-cancel` → sheet `sheet-usage-preview` (text `usage-preview-text`,
`usage-preview-data` ("Show the exact data", expands `usage-preview-json`), `btn-usage-email` (opens the email app,
to the developer), `btn-usage-share` (Share another way),
`btn-usage-share-cancel`) → after sending, dialog `dialog-usage-thanks` with `btn-usage-thanks-close`. Reach out invitation `reach-out-usage-invite` with `btn-invite-review`,
`btn-invite-later`, `btn-invite-never`.

## Gift ideas (F-022)
Profile section `section-gift-ideas` (after Facts): `btn-add-gift-idea` opens the gift idea sheet; rows
`gift-idea-<id>` with checkbox `gift-given-<id>` and ⋮ `gift-menu-<id>` (`gift-edit-<id>`, on given ideas `gift-given-date-<id>` → date picker up to today, `gift-delete-<id>`, Undo
`btn-undo`); history toggle `btn-gift-history` ("Given (n)"). Sheet: `field-gift-idea`, `btn-save-gift-idea` right
under the field, then (only when adding) `gift-suggestions` with rows `gift-suggestion-<n>` under "Fits their
interests" and "Other ideas". The list is part of the sheet's scroll, so it never covers Save.

## Screen-reader helpers (ISSUE-015, ISSUE-016)
`SpokenText(text, spoken:)`: short text on screen, a full spoken label (dates). `AppFilterChip.semanticLabel` and
`PersonRowHeader.subtitleSpoken` do the same for chips and card subtitles. `keepTooltipSemantics`: the `builder:` for
Flutter's date / time pickers. The Upcoming "+" (`btn-upcoming-add`) is read "Add a reconnect or date".
