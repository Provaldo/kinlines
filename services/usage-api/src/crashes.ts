// Crash report format 1 (crash-report-format.md, ADR-0028, threat model T22). Refuse, never repair:
// the only change made is cleaning the comment (T19).
import { cleanComment, commentFlags, type CommentFlag } from './comment';
import { maxCommentChars, maxCount, maxCrashFrames, maxCrashProblems } from './config';

export interface Problem {
  type: string;
  count: number;
  first: string;
  last: string;
  app: string | null;
  frames: string[];
}

export interface CrashReport {
  format: 1;
  report: string;
  app: string | null;
  flavor: 'prod' | 'dev';
  platform: 'android' | 'ios';
  os: string | null;
  sent: string;
  problems: Problem[];
  comment?: string;
}

export type CrashValidation =
  | { ok: true; report: CrashReport; flags: CommentFlag[] }
  | { ok: false; reason: string };

const uuid = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/u;
const appVersion = /^[0-9A-Za-z.+\- ()]{1,32}$/u;
const osVersion = /^(Android|iOS) [0-9A-Za-z.() ]{1,32}$/u;
const isoDay = /^\d{4}-\d{2}-\d{2}$/u;
/** What the app's type cleaning lets through (BR-CRASH-01). */
const typeName = /^(\?|[A-Za-z_$][A-Za-z0-9_$<>, ?]{0,79})$/u;
/** A Kinlines frame with file, line and function; else only a package or SDK library; else `?`. */
const frame =
  /^(kinlines\/[a-z0-9_/]+\.dart(:\d{1,6})? [A-Za-z0-9_.<>$ ]{1,120}|package:[a-z0-9_]{1,64}|dart:[a-z_]{1,32}|\?)$/u;

const topLevel = new Set(['format', 'report', 'app', 'flavor', 'platform', 'os', 'sent', 'problems', 'comment']);
const problemKeys = ['type', 'count', 'first', 'last', 'app', 'frames'];

class Invalid extends Error {}

function fail(reason: string): never {
  throw new Invalid(reason);
}

function isObject(v: unknown): v is Record<string, unknown> {
  return typeof v === 'object' && v !== null && !Array.isArray(v);
}

function day(v: unknown, where: string): number {
  if (typeof v !== 'string' || !isoDay.test(v)) fail(`${where}: date`);
  const ms = Date.parse(`${v}T00:00:00Z`);
  if (Number.isNaN(ms) || new Date(ms).toISOString().slice(0, 10) !== v) fail(`${where}: date`);
  return ms / 86_400_000;
}

function version(v: unknown, where: string): void {
  if (v !== null && (typeof v !== 'string' || !appVersion.test(v))) fail(where);
}

function check(input: unknown, today: number): { report: CrashReport; flags: CommentFlag[] } {
  if (!isObject(input)) fail('not an object');
  for (const k of Object.keys(input)) if (!topLevel.has(k)) fail(`unknown field ${k}`);
  for (const k of topLevel) if (k !== 'comment' && !Object.hasOwn(input, k)) fail(`missing ${k}`);

  if (input.format !== 1) fail('format');
  if (typeof input.report !== 'string' || !uuid.test(input.report)) fail('report');
  version(input.app, 'app');
  if (input.flavor !== 'prod' && input.flavor !== 'dev') fail('flavor');
  if (input.platform !== 'android' && input.platform !== 'ios') fail('platform');
  if (input.os !== null && (typeof input.os !== 'string' || !osVersion.test(input.os))) fail('os');
  const sent = day(input.sent, 'sent');
  // A phone's local day can be ahead of UTC (up to +14 h).
  if (sent > today + 1) fail('sent: future');

  if (!Array.isArray(input.problems)) fail('problems');
  if (input.problems.length < 1 || input.problems.length > maxCrashProblems) fail('problems: count');
  input.problems.forEach((p, i) => {
    const where = `problems[${i}]`;
    if (!isObject(p)) fail(where);
    const keys = Object.keys(p);
    if (keys.length !== problemKeys.length || !problemKeys.every((k) => Object.hasOwn(p, k))) fail(`${where}: fields`);
    if (typeof p.type !== 'string' || !typeName.test(p.type)) fail(`${where}.type`);
    if (typeof p.count !== 'number' || !Number.isInteger(p.count) || p.count < 1 || p.count > maxCount) {
      fail(`${where}.count`);
    }
    const first = day(p.first, `${where}.first`);
    const last = day(p.last, `${where}.last`);
    if (first > last || last > sent) fail(`${where}: days`);
    version(p.app, `${where}.app`);
    if (!Array.isArray(p.frames) || p.frames.length > maxCrashFrames) fail(`${where}.frames`);
    for (const f of p.frames) if (typeof f !== 'string' || !frame.test(f)) fail(`${where}.frames`);
  });

  const report = { ...input } as unknown as CrashReport;
  let flags: CommentFlag[] = [];
  if (Object.hasOwn(input, 'comment')) {
    if (typeof input.comment !== 'string') fail('comment');
    const comment = cleanComment(input.comment);
    if ([...comment].length > maxCommentChars) fail('comment: too long');
    if (comment === '') delete report.comment;
    else {
      report.comment = comment;
      flags = commentFlags(comment);
    }
  }
  return { report, flags };
}

/** Validates a parsed crash report against format 1. `now` decides how far `sent` may be in the future. */
export function validateCrashReport(input: unknown, now: Date): CrashValidation {
  try {
    const today = Math.floor(now.getTime() / 86_400_000);
    return { ok: true, ...check(input, today) };
  } catch (e) {
    if (e instanceof Invalid) return { ok: false, reason: e.message };
    throw e;
  }
}
