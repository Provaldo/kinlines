// Storage behind an interface, so the handler is tested without D1. Parameterised queries only (T5).
import type { CommentFlag } from './comment';
import type { CrashReport } from './crashes';
import type { Report } from './validate';

export interface ReportRow {
  report: Report;
  flags: CommentFlag[];
}

export interface CrashRow {
  report: CrashReport;
  flags: CommentFlag[];
}

export interface Store {
  /** The public key registered for this report id, or null. */
  installKey(report: string): Promise<string | null>;
  /** Registers the key if the id has none yet; returns the key that is registered afterwards. */
  registerInstall(report: string, publicKey: string): Promise<string>;
  /** True when this (report, until) is already stored (a repeat replaces it). */
  hasReport(report: string, until: string): Promise<boolean>;
  /** New rows received since 00:00 UTC today. */
  rowsToday(): Promise<number>;
  /** Insert, or replace the same (report, until). */
  putReport(row: ReportRow): Promise<void>;
  /** F-025: crash reports received since 00:00 UTC today, all installs or one. */
  crashesToday(report?: string): Promise<number>;
  /** F-025: always a new row (each send is its own report). */
  putCrash(row: CrashRow): Promise<void>;
  /** Retention (Q4): rows older than 6 months, then installs with no rows left. */
  deleteExpired(): Promise<void>;
}

export class D1Store implements Store {
  constructor(private readonly db: D1Database) {}

  async installKey(report: string): Promise<string | null> {
    const row = await this.db.prepare('SELECT public_key FROM installs WHERE report = ?').bind(report).first<{ public_key: string }>();
    return row?.public_key ?? null;
  }

  async registerInstall(report: string, publicKey: string): Promise<string> {
    await this.db.prepare('INSERT OR IGNORE INTO installs (report, public_key) VALUES (?, ?)').bind(report, publicKey).run();
    return (await this.installKey(report)) ?? publicKey;
  }

  async hasReport(report: string, until: string): Promise<boolean> {
    const row = await this.db.prepare('SELECT 1 AS found FROM reports WHERE report = ? AND until = ?').bind(report, until).first();
    return row !== null;
  }

  async rowsToday(): Promise<number> {
    const row = await this.db
      .prepare("SELECT COUNT(*) AS n FROM reports WHERE received_at >= date('now')")
      .first<{ n: number }>();
    return row?.n ?? 0;
  }

  async putReport({ report, flags }: ReportRow): Promise<void> {
    await this.db
      .prepare(
        `INSERT INTO reports (report, until, since, app, platform, lang, body, flags)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?)
         ON CONFLICT (report, until) DO UPDATE SET
           since = excluded.since, app = excluded.app, platform = excluded.platform, lang = excluded.lang,
           body = excluded.body, flags = excluded.flags, received_at = datetime('now')`,
      )
      .bind(report.report, report.until, report.since, report.app, report.platform, report.lang, JSON.stringify(report), flags.join(','))
      .run();
  }

  async crashesToday(report?: string): Promise<number> {
    const sql = "SELECT COUNT(*) AS n FROM crash_reports WHERE received_at >= date('now')";
    const row = await (report === undefined
      ? this.db.prepare(sql)
      : this.db.prepare(`${sql} AND report = ?`).bind(report)
    ).first<{ n: number }>();
    return row?.n ?? 0;
  }

  async putCrash({ report, flags }: CrashRow): Promise<void> {
    await this.db
      .prepare(
        `INSERT INTO crash_reports (report, sent, app, flavor, platform, os, body, flags)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?)`,
      )
      .bind(report.report, report.sent, report.app, report.flavor, report.platform, report.os, JSON.stringify(report), flags.join(','))
      .run();
  }

  async deleteExpired(): Promise<void> {
    await this.db.batch([
      this.db.prepare("DELETE FROM reports WHERE received_at < datetime('now', '-6 months')"),
      this.db.prepare("DELETE FROM crash_reports WHERE received_at < datetime('now', '-6 months')"),
      this.db.prepare(
        `DELETE FROM installs WHERE created_at < datetime('now', '-6 months')
           AND report NOT IN (SELECT report FROM reports) AND report NOT IN (SELECT report FROM crash_reports)`,
      ),
    ]);
  }
}
