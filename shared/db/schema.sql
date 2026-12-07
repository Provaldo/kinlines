-- Circles canonical schema (SQLite). Framework-agnostic source of truth that
-- every implementation mirrors (shared/README.md). Matches docs/domain/data-model.md.
-- Flutter: drift schema version 16 (apps/flutter/lib/core/database/tables.dart);
-- generated snapshots in apps/flutter/drift_schemas/.
--
-- Conventions: ids are UUID v4 text; timestamps are UTC ISO-8601 text;
-- deleted_at = soft delete (BR-DATA-01); booleans are 0/1.

-- Version 1: no tables (app skeleton).

-- Version 2 (F-001, F-002) -------------------------------------------------

CREATE TABLE circles (
  id           TEXT    NOT NULL PRIMARY KEY,
  created_at   TEXT    NOT NULL,
  updated_at   TEXT    NOT NULL,
  deleted_at   TEXT,
  name         TEXT,                      -- NULL = untouched default (BR-CIRCLE-07)
  default_key  TEXT,                      -- close_friends | friends | family | romantic | flirts | business | acquaintances
  color_token  TEXT    NOT NULL,          -- accent hue: rose | orange | amber | mint | teal | sky | violet | magenta
  icon         TEXT,                      -- reserved (unused in M1)
  sort_order   INTEGER NOT NULL,          -- BR-CIRCLE-06
  is_default   INTEGER NOT NULL DEFAULT 0 CHECK (is_default IN (0, 1)),
  reminder_rules TEXT,                    -- v7: JSON rules (BR-REM-06), v8: lists of {n, unit}; NULL = app defaults
  off_at       TEXT,                      -- v15: turned off (BR-CIRCLE-08); NULL = on
  paused_at    TEXT                       -- v15: paused (BR-CIRCLE-09); NULL = not paused
);

CREATE TABLE people (
  id               TEXT    NOT NULL PRIMARY KEY,
  created_at       TEXT    NOT NULL,
  updated_at       TEXT    NOT NULL,
  deleted_at       TEXT,
  circle_id        TEXT    NOT NULL REFERENCES circles (id),   -- BR-CIRCLE-01
  first_name       TEXT    NOT NULL,                           -- BR-PERSON-01
  last_name        TEXT,
  display_name     TEXT,                                       -- nickname (BR-PERSON-02)
  photo_path       TEXT,                                       -- reserved
  notes            TEXT,
  phone_contact_id TEXT,                                       -- phone contact link (F-010)
  is_favorite      INTEGER NOT NULL DEFAULT 0 CHECK (is_favorite IN (0, 1)),
  archived_at      TEXT,                                       -- BR-PERSON-05
  search_key       TEXT    NOT NULL DEFAULT ''                 -- normalized names (BR-PERSON-03/04)
);

-- Seed on database creation only (BR-CIRCLE-05): 7 rows with default_key set,
-- name NULL, is_default 1, sort_order 0..6 in the order listed above.

-- Version 3 (F-003) --------------------------------------------------------

CREATE TABLE facts (
  id          TEXT    NOT NULL PRIMARY KEY,
  created_at  TEXT    NOT NULL,
  updated_at  TEXT    NOT NULL,
  deleted_at  TEXT,
  person_id   TEXT    NOT NULL REFERENCES people (id),
  type        TEXT    NOT NULL,   -- nickname | inside_joke | occupation | education | dream | fear | hope | habit |
                                  -- like | dislike | health | important_info | other
  title       TEXT,
  body        TEXT    NOT NULL,                                  -- BR-FACT-01
  pinned      INTEGER NOT NULL DEFAULT 0 CHECK (pinned IN (0, 1)),
  sensitive   INTEGER NOT NULL DEFAULT 0 CHECK (sensitive IN (0, 1))  -- BR-FACT-03
);

CREATE TABLE person_links (
  id                TEXT NOT NULL PRIMARY KEY,
  created_at        TEXT NOT NULL,
  updated_at        TEXT NOT NULL,
  deleted_at        TEXT,
  person_id         TEXT NOT NULL REFERENCES people (id),   -- owner
  related_person_id TEXT REFERENCES people (id),            -- exactly one of related_person_id / name (BR-LINK-01)
  name              TEXT,
  relation          TEXT NOT NULL,  -- partner | parent | child | sibling | friend | colleague | boss | employee | pet | other
  notes             TEXT
);

-- Version 4 (F-004) --------------------------------------------------------
-- people.birthday removed (never used; birthdays live in important_dates).

CREATE TABLE important_dates (
  id                    TEXT NOT NULL PRIMARY KEY,
  created_at            TEXT NOT NULL,
  updated_at            TEXT NOT NULL,
  deleted_at            TEXT,
  person_id             TEXT NOT NULL REFERENCES people (id),
  kind                  TEXT NOT NULL,                    -- birthday | anniversary | name_day | custom
  label                 TEXT,                             -- required for custom
  date                  TEXT NOT NULL,                    -- YYYY-MM-DD or --MM-DD (BR-DATE-01)
  recurrence            TEXT NOT NULL DEFAULT 'yearly',   -- yearly | none (only custom may be none)
  reminders             TEXT                              -- v8: JSON [{n, unit}] (BR-REM-08); NULL = circle rule, '[]' = off
);

-- Version 5 (F-005) --------------------------------------------------------

CREATE TABLE interactions (
  id           TEXT NOT NULL PRIMARY KEY,
  created_at   TEXT NOT NULL,
  updated_at   TEXT NOT NULL,
  deleted_at   TEXT,
  person_id    TEXT NOT NULL REFERENCES people (id),
  occurred_at  TEXT NOT NULL,                     -- UTC, never in the future (BR-INT-01)
  medium       TEXT NOT NULL,                     -- call | video_call | message | social_media | email | in_person | other
  initiated_by TEXT NOT NULL DEFAULT 'unknown',   -- me | them | unknown
  notes        TEXT
);
CREATE INDEX interactions_person_time ON interactions (person_id, occurred_at);

-- Version 6 (F-006) --------------------------------------------------------

CREATE TABLE follow_ups (
  id                          TEXT NOT NULL PRIMARY KEY,
  created_at                  TEXT NOT NULL,
  updated_at                  TEXT NOT NULL,
  deleted_at                  TEXT,
  person_id                   TEXT NOT NULL REFERENCES people (id),
  due_date                    TEXT NOT NULL,                 -- local day YYYY-MM-DD (BR-FU-01)
  topics                      TEXT,                          -- private (BR-FU-05)
  status                      TEXT NOT NULL DEFAULT 'open',  -- open | done | dismissed
  notify                      INTEGER CHECK (notify IN (0, 1)),  -- Yes / No, default Yes; NULL only before v14 (BR-REM-06)
  completed_by_interaction_id TEXT REFERENCES interactions (id)  -- BR-REM-04
);

-- Version 7 (F-007) --------------------------------------------------------
-- circles.reminder_rules added; important_dates.reminder_offsets_days became
-- nullable and the old '[]' default was migrated to NULL (see above).

CREATE TABLE app_settings (
  key   TEXT NOT NULL PRIMARY KEY,   -- reminders_enabled | reminder_time | reminder_permission_asked
  value TEXT NOT NULL              -- 'true' / 'false'; reminder_time is HH:MM (local)
);

-- Version 8 (F-007 change 1) ------------------------------------------------
-- important_dates.reminder_offsets_days (day numbers) renamed to reminders and
-- converted to [{"n": 1, "unit": "week"}, ...] (unit: hour | day | week |
-- month); circles.reminder_rules lists converted the same way.

-- Version 9 (F-008) ----------------------------------------------------------

CREATE TABLE communication_goals (
  id              TEXT    NOT NULL PRIMARY KEY,
  created_at      TEXT    NOT NULL,
  updated_at      TEXT    NOT NULL,
  deleted_at      TEXT,                          -- unused: rows are replaced or deleted
  owner_type      TEXT    NOT NULL,              -- circle | person
  owner_id        TEXT    NOT NULL,
  cadence_count   INTEGER NOT NULL,              -- 1–10 (BR-GOAL-01)
  cadence_period  TEXT    NOT NULL,              -- week | month | quarter | year
  preferred_media TEXT    NOT NULL DEFAULT '[]', -- JSON list of medium keys
  enabled         INTEGER NOT NULL DEFAULT 1 CHECK (enabled IN (0, 1)),  -- person: 0 = "No goal"
  UNIQUE (owner_type, owner_id)
);
-- The migration (and a fresh install) seeds the default circle goals (BR-GOAL-07).

-- Version 10 (F-010) ---------------------------------------------------------

ALTER TABLE people ADD COLUMN phone_contact_synced_at TEXT;  -- last import / Update from phone

CREATE TABLE contact_methods (
  id          TEXT    NOT NULL PRIMARY KEY,
  created_at  TEXT    NOT NULL,
  updated_at  TEXT    NOT NULL,
  deleted_at  TEXT,                                   -- BR-DATA-01
  person_id   TEXT    NOT NULL REFERENCES people (id),
  kind        TEXT    NOT NULL,  -- phone | email | whatsapp | viber | signal | telegram | instagram | messenger | facebook | linkedin | other
  value       TEXT    NOT NULL,  -- as entered (BR-CONTACT-04); '' = number app on the primary mobile
  label       TEXT,              -- mobile | home | work | other (phone, email); free text (other)
  is_primary  INTEGER NOT NULL DEFAULT 0 CHECK (is_primary IN (0, 1))  -- at most one phone and one email per person
);
CREATE INDEX contact_methods_person ON contact_methods (person_id);

-- Version 11 (F-015) ---------------------------------------------------------

ALTER TABLE people ADD COLUMN met_where TEXT;  -- where we met (BR-CARD-04)
ALTER TABLE people ADD COLUMN met_on    TEXT;  -- YYYY-MM-DD, local day

CREATE TABLE my_cards (
  id          TEXT    NOT NULL PRIMARY KEY,
  created_at  TEXT    NOT NULL,
  updated_at  TEXT    NOT NULL,
  deleted_at  TEXT,                          -- BR-DATA-01
  label       TEXT    NOT NULL,              -- "Work", for the user only
  first_name  TEXT    NOT NULL,
  last_name   TEXT,
  title       TEXT,
  company     TEXT,
  note        TEXT,                          -- "What I do", shared
  methods     TEXT    NOT NULL DEFAULT '[]', -- JSON [{kind, value, label?, primary?}]
  is_default  INTEGER NOT NULL DEFAULT 0 CHECK (is_default IN (0, 1)),
  sort_order  INTEGER NOT NULL
);

-- Version 12 (F-016) ---------------------------------------------------------

ALTER TABLE follow_ups ADD COLUMN due_time TEXT;                        -- local HH:MM, NULL = daily reminder time (BR-PLAN-04)
ALTER TABLE follow_ups ADD COLUMN origin   TEXT NOT NULL DEFAULT 'manual';  -- manual | weekly_plan (BR-PLAN-03)

-- Version 13 (ISSUE-012) ------------------------------------------------------
-- No table change: people.search_key is recomputed (symbols become word breaks, BR-PERSON-04).

-- Version 14 (owner 2026-12-03) ---------------------------------------------
-- No table change: follow_ups.notify NULL ("like the circle") becomes the circle's choice (1 when it had none);
-- circles.reminder_rules drops the "follow_up" key. Circles keep their date rules (BR-REM-06).

-- Version 15 (F-020) -------------------------------------------------------------
-- circles.off_at, circles.paused_at (both NULL for existing circles: on, not paused).

-- Version 16 (F-022) -------------------------------------------------------------

CREATE TABLE gift_ideas (
  id          TEXT    NOT NULL PRIMARY KEY,
  created_at  TEXT    NOT NULL,
  updated_at  TEXT    NOT NULL,
  deleted_at  TEXT,                          -- BR-DATA-01
  person_id   TEXT    NOT NULL REFERENCES people (id),
  text        TEXT    NOT NULL,              -- trimmed, 1-200 chars (BR-GIFT-01); private (BR-GIFT-04)
  given_on    TEXT                           -- local YYYY-MM-DD it was given; NULL = still an idea
);
CREATE INDEX gift_ideas_person ON gift_ideas (person_id);

-- Version 17 (F-017, ADR-0023) ---------------------------------------------------

CREATE TABLE usage_counts (
  day    TEXT    NOT NULL,                   -- local YYYY-MM-DD
  key    TEXT    NOT NULL,                   -- from the fixed list only (BR-USAGE-01), e.g. tab.people
  count  INTEGER NOT NULL,
  PRIMARY KEY (day, key)
);                                           -- in backups, restored only when chosen (BR-USAGE-05)
