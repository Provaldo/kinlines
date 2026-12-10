-- Circles usage API (ADR-0024, usage-report-format.md). No IPs, ever.

-- Trust on first use: the public key that signed an install's first report.
CREATE TABLE installs (
  report      TEXT PRIMARY KEY,           -- the report id (random UUID per install)
  public_key  TEXT NOT NULL,              -- SPKI DER, base64
  created_at  TEXT NOT NULL DEFAULT (datetime('now'))
);

-- One row per (report, until): a repeat replaces, never adds (T2).
CREATE TABLE reports (
  report      TEXT NOT NULL REFERENCES installs(report),
  until       TEXT NOT NULL,              -- YYYY-MM-DD, the day the report was made
  since       TEXT,
  app         TEXT,
  platform    TEXT NOT NULL,
  lang        TEXT NOT NULL,
  body        TEXT NOT NULL,              -- the validated report, comment cleaned (JSON)
  flags       TEXT NOT NULL DEFAULT '',   -- comma list: markup, formula, script, prompt
  received_at TEXT NOT NULL DEFAULT (datetime('now')),
  PRIMARY KEY (report, until)
);

CREATE INDEX reports_received_at ON reports (received_at);
