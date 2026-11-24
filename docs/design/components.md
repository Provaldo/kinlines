# Component inventory

Framework-agnostic spec of the design system. Each implementation builds exactly these components, with the same
names and the same **test identifiers** (used by widget tests and Maestro). Add a component here before building it.

| Component | Purpose | Variants / states | Test id pattern | Status |
|---|---|---|---|---|
| `AppButton` | Primary/secondary/text actions | primary, secondary, text, destructive; loading, disabled | `btn-<action>` | ✅ |
| `AppTextField` | Text input | single/multi-line, error, disabled | `field-<name>` | ✅ |
| `PersonAvatar` | Photo or initials with circle color ring, optional status dot (always paired with text) | sizes S/M/L | `avatar-<personId>` | ✅ |
| `PersonTile` | Person row in lists | with status chip, last-contacted | `person-<personId>` | ✅ |
| `CircleChip` | Circle label / filter | selected, unselected | `circle-<circleId>` | ✅ |
| `StatusBadge` | OnTrack / DueSoon / Due / Overdue: color + icon + text | 4 states | `status-<state>` (`on-track`, `due-soon`, `due`, `overdue`) | ✅ |
| `FactCard` | A fact by type; sensitive ones collapsed until tapped | normal, pinned, sensitive | `fact-<factId>` | ✅ |
| `InteractionItem` | Timeline bubble: mine on the right, theirs on the left, with a "who reached out" label | mine, theirs, unknown; notes / no notes | `interaction-<id>` | ✅ |
| `QuickActionBar` | Round 48 dp buttons with a text label under each (Call, SMS, Email, chat apps), scrolls sideways | only available actions are passed in | `qa-<kind>` | ✅ |
| `EmptyState` | Illustration + message + CTA | — | `empty-<screen>` | ✅ |
| `AppCard` | Surface container; selectable option card with accent outline | plain, tappable, selected | `card-<name>` | ✅ |
| `AppFilterChip` | Neutral single-select filter (All, Favorites, Archived) | selected, unselected, icon | `filter-<name>` | ✅ |
| `SectionHeader` | Grouping headers | with action | — | ✅ |

Screens use stable ids too: `screen-reach-out`, `screen-people`, `screen-person-<id>`, `screen-settings`.

Contact methods (F-010): person page `contact-<methodId>`, `btn-add-contact`; person form rows by position
`contact-row-<i>`, `field-contact-<i>`, `field-contact-label-<i>` (Other), `contact-label-<i>` → `label-option-<label>`,
`contact-primary-<i>`, `btn-remove-contact-<i>`; `btn-add-phone`, `btn-add-email`, `btn-add-app` → `app-option-<kind>`.

Import (F-010): `screen-import-contacts`, `menu-import-contacts` (People +), `empty-contacts-explainer` →
`btn-allow-contacts`, `empty-contacts-blocked` → `btn-open-settings`, `field-import-search`, `import-contact-<phoneId>`,
`import-circle` → `import-circle-<circleId>`, `btn-import`, `empty-contacts`, `empty-import-search`; Add person form
`btn-import-from-phone`; person menu `menu-update-from-phone`. Settings: `settings-phone-region` →
`screen-phone-region`, `region-auto`, `region-<ISO>` (ADR-0018).

Quick actions (F-011): person page `qa-<kind>` (`call`, `sms`, `email`, `whatsapp`, `viber`, `signal`, `telegram`,
`instagram`, `messenger`, `facebook`, `linkedin`); Reach out card `qa-<kind>-<personId>`, `btn-reach-out-more-<personId>`;
`sheet-quick-actions` (long-press on a People row / More) with `qa-<kind>` rows and `btn-qa-add-contact`;
`sheet-log-this` with `btn-log-this`, `btn-log-this-edit`, `btn-log-this-not-now`.
