-- Crash reports (ADR-0028, crash-report-format.md). No IPs, no messages, ever.
-- Signed with the same install key as usage reports (installs table, trust on first use).

CREATE TABLE crash_reports (
  id          INTEGER PRIMARY KEY AUTOINCREMENT,
  report      TEXT NOT NULL REFERENCES installs(report),
  sent        TEXT NOT NULL,              -- YYYY-MM-DD, the phone's day of sending
  app         TEXT,
  flavor      TEXT NOT NULL,
  platform    TEXT NOT NULL,
  os          TEXT,
  body        TEXT NOT NULL,              -- the validated report, comment cleaned (JSON)
  flags       TEXT NOT NULL DEFAULT '',   -- comma list: markup, formula, script, prompt
  received_at TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE INDEX crash_reports_received_at ON crash_reports (received_at);
CREATE INDEX crash_reports_report ON crash_reports (report, received_at);
