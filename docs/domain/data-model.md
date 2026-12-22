# Data model (canonical)

Framework-agnostic. The physical schema in `shared/db/schema.sql` must match this document.
All IDs are UUID v4 strings (sync-friendly, see ADR-0003). All timestamps are UTC ISO-8601; dates without time
(birthdays) are stored as `YYYY-MM-DD` (year optional → `--MM-DD`). Every table has `created_at`, `updated_at`,
and `deleted_at` (soft delete, needed for future sync).

```mermaid
erDiagram
  CIRCLE ||--o{ PERSON : groups
  CIRCLE ||--o| COMMUNICATION_GOAL : "default goal"
  PERSON ||--o| COMMUNICATION_GOAL : "override"
  PERSON ||--o{ FACT : has
  PERSON ||--o{ GIFT_IDEA : "gift ideas for"
  PERSON ||--o{ IMPORTANT_DATE : has
  PERSON ||--o{ PERSON_LINK : "important people"
  PERSON ||--o{ INTERACTION : "logged with"
  PERSON ||--o{ FOLLOW_UP : "planned with"
  PERSON ||--o{ CONTACT_METHOD : "reachable via"
```

## Entities
### Circle
`id`, `name?`, `default_key?`, `color_token`, `icon?`, `sort_order`, `is_default` (seeded), timestamps.
`color_token` is an accent hue name (`rose`, `sky`, …). An untouched default circle has `name = NULL` and is shown by
its localized `default_key`; renaming sets `name` (BR-CIRCLE-07).
Seeded defaults (F-002): close_friends, friends, family, romantic, flirts, business, acquaintances.
`reminder_rules?` (F-007): JSON map date kind → offsets in days, e.g.
`{"birthday": [], "custom": [0]}` (a `follow_up` key existed until schema v14);
missing kinds / NULL = app defaults (BR-REM-06).
F-020 (schema v15): `off_at?` (turned off, BR-CIRCLE-08; its people keep `circle_id` but show without a circle),
`paused_at?` (paused, BR-CIRCLE-09).

### Person
`id`, `circle_id`, `first_name`, `last_name?`, `display_name?` (nickname shown in lists), `photo_path?`,
`notes?` (free text), `phone_contact_id?`
(link to the device contact, F-010), `phone_contact_synced_at?`, `is_favorite`, `archived_at?`, timestamps.
`search_key` (derived, stored): normalized first + last + display name for search and sorting (BR-PERSON-03/04),
maintained by the repository.

### MyCard (F-015)
`id`, `label` (e.g. Work), `first_name`, `last_name?`, `title?`, `company?`, `note?`, `methods` (JSON list of
`{kind, value, label?}`, kinds as ContactMethod), `is_default`, `sort_order`, timestamps. Person gets `met_where?`
and `met_on?` (`YYYY-MM-DD`). Schema v11.

### ContactMethod
`id`, `person_id`, `kind` (phone | email | whatsapp | viber | signal | telegram | instagram | messenger | facebook |
linkedin | other), `value` (number as entered, email, handle or link; empty for a number-based app on the primary
mobile), `label?` (mobile / home / work / other for phones and emails; free text for `other`), `is_primary` (one phone
and one email per person: the first marked, else the first), timestamps. Number-based apps without a value use the
primary mobile number, else the first mobile; unlabelled numbers count as mobile (F-010). Telegram's value is a number
or a username (stored without `@`). Index on `person_id`. Schema v10.

### Fact
`id`, `person_id`, `type` (nickname | inside_joke | occupation | education | dream | fear | hope | habit |
like | dislike | health | important_info | other), `title?`, `body`, `pinned`, `sensitive` (BR-FACT-03), timestamps.

### GiftIdea (F-022)
`id`, `person_id`, `text` (trimmed, 1–200, BR-GIFT-01), `given_on?` (local day `YYYY-MM-DD`; NULL = still an idea),
timestamps. Private: never in notifications or logs (BR-GIFT-04). Index on `person_id`. Schema v16.

### UsageCount (F-017, ADR-0023)
`day` (local `YYYY-MM-DD`), `key` (from the fixed list in the domain layer, BR-USAGE-01: `app.open`, `tab.*`,
feature keys such as `interaction.log`, `setting.*`), `count`; primary key (`day`, `key`). No names, ids or values.
In backups, restored only when the user ticks Usage numbers (F-017 change 6); cleared by Delete all data
(BR-USAGE-05). Schema v17.

### PersonLink (important people)
`id`, `person_id`, `related_person_id?`, `name?` (when not a Person in the app), `relation`
(partner | parent | child | sibling | friend | colleague | boss | employee | pet | other), `notes?`, timestamps.
Exactly one of `related_person_id` / `name` is set (BR-LINK-01); the reverse relation is derived (BR-LINK-02).

### ImportantDate
`id`, `person_id`, `kind` (birthday | anniversary | name_day | custom), `label?`, `date`, `recurrence`
(none | yearly), `reminders?` (`NULL` = circle rule, `[]` = off, else a list of `{n, unit}`, e.g. 1 week + 0 days; BR-REM-06/08;
`reminder_offsets_days` until schema v8), timestamps.

### Interaction
`id`, `person_id`, `occurred_at`, `medium` (call | video_call | message | social_media | email | in_person | other),
`initiated_by` (me | them | unknown), `notes?`, timestamps. (No quality rating, F-005 decision.)
Index on (`person_id`, `occurred_at`) for timelines and last-contacted.

### FollowUp
`id`, `person_id`, `due_date` (local day `YYYY-MM-DD`, F-006 decision), `topics?` (what to talk about),
`status` (open | done | dismissed), `completed_by_interaction_id?`, `notify` (Yes / No, default Yes; NULL only before schema v14), timestamps.
Schema v14 changes no table: follow-ups' NULL `notify` ("like the circle") becomes the circle's choice, and
`circles.reminder_rules` drops `follow_up` (BR-REM-06, owner 2026-12-03).

Schema v13 changes no table: it recomputes `people.search_key` (symbols are word breaks, ISSUE-012).

F-016 (schema v12): `due_time?` (local `HH:MM`, NULL = daily reminder time), `origin` (manual | weekly_plan;
default manual).

### AppSetting (F-007, ADR-0015)
`key` (primary key), `value` (text). Keys: `reminders_enabled`, `reminder_time` (HH:MM), `reminder_permission_asked` (the explainer was shown, AC7),
`reach_out_summary` (F-009), `phone_region` (ISO country for phone numbers; absent = Automatic, F-010, ADR-0018),
`app_language` (language code picked in Settings; absent = the phone's language, ADR-0014),
`app_lock_enabled`, `app_lock_method` (biometric | pin), `app_lock_timeout_seconds` (absent = 60), `hide_in_recents`
(F-012, ADR-0020), `install_id` (UUID made on first start), `last_backup_at` (F-013, ADR-0021), `tour_seen`
(comma list of the tour parts seen: `welcome`, `map`, `reach_out`, `people`, `person`, `upcoming`, `settings`;
F-014 change 1, BR-TOUR-01), `tour_completed` (v1: the whole tour was finished or skipped; read as all seen). F-016: `weekly_plan_enabled`,
`weekly_plan_day` (ISO weekday 1–7), `weekly_plan_time` (HH:MM), `weekly_plan_last_saved`, `weekly_plan_card_dismissed`
(each the week's Monday). F-021: `upcoming_view` (`calendar` | `list`; absent = calendar). F-026: `theme_mode` (`light` | `dark`; absent = the phone's setting), `color_theme` (a colour theme id, e.g. `sand`; absent or unknown = the default, ADR-0029). F-017: `usage_enabled` (`false` = counting off;
absent = on), `usage_since` (local day counting started or was reset), `usage_invite` (`never` after "Don't ask
again" or a share), `usage_invite_later` (local day "Not now" was tapped), `usage_report_id` (random UUID for reports, F-017 change 2);
all device-only (BR-BACKUP-05). `weekly_plan_card_dismissed` now
hides Reach out's planning-day nudge (BR-UP-04).
No schema change for M8. The PIN hash and lock counters live in secure storage, not in the database (ADR-0020).

### Backup file (F-013, ADR-0021)
A SQLCipher database encrypted with a key derived from the backup password: copies of all tables above at the
app's schema version, plus `backup_info` (`format_version`, `schema_version`, `created_at`,
`install_id`, row counts). Extension `.kinlinesbackup` (`.circlesbackup` before ADR-0026; still restores, opening never checks the extension).

### CommunicationGoal
`id`, `owner_type` (circle | person), `owner_id` (unique with `owner_type`), `cadence_count` (1–10),
`cadence_period` (week | month | quarter | year), `preferred_media` (JSON list of Medium), `enabled`, timestamps.
A person-level goal overrides the circle goal; a disabled person-level goal means "No goal" (BR-GOAL-02). Birthday
reminders moved to circle reminder rules (F-007). Schema v9 (F-008).

## Derived (not stored)
- `last_interaction_at(person)`, `contact_status(person)`: computed from goals and interactions (BR-GOAL-*).
