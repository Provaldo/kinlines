// Format 1 and 2 validation (usage-report-format.md, threat model T5). Refuse, never repair:
// the only change made is cleaning the comment (T19).
import { cleanComment, commentFlags, type CommentFlag } from './comment';
import {
  appearances,
  earliestSince,
  feedbackParts,
  feedbackRatings,
  maxCommentChars,
  maxCount,
  maxKeys,
  maxSize,
} from './config';

export interface Week {
  w: number;
  days: number;
  of: number;
  counts: Record<string, number>;
}

export interface Report {
  format: 1 | 2;
  report: string;
  app: string | null;
  platform: 'android' | 'ios';
  lang: string;
  since: string | null;
  until: string;
  sizes: { people: number; circles: number; openReconnects: number };
  weeks: Week[];
  settings: Record<string, number>;
  feedback: Record<string, string>;
  /** Format 2 (F-026): the chosen appearance and colour theme. */
  prefs?: { appearance: string; colors: string };
  comment?: string;
}

export type Validation =
  | { ok: true; report: Report; flags: CommentFlag[] }
  | { ok: false; reason: string };

const uuid = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/u;
const appVersion = /^[0-9A-Za-z.+\- ()]{1,32}$/u;
const language = /^[a-z]{2,3}(-[A-Z]{2})?$/u;
const usageKey = /^[a-z_]+(\.[a-z_]+)*$/u;
const isoDay = /^\d{4}-\d{2}-\d{2}$/u;
/** A colour theme's token key: a short lowercase word. Not a fixed list, so a new theme needs no server release. */
const colorTheme = /^[a-z]{1,20}$/u;

const topLevel = new Set([
  'format', 'report', 'app', 'platform', 'lang', 'since', 'until',
  'sizes', 'weeks', 'settings', 'feedback', 'prefs', 'comment',
]);

class Invalid extends Error {}

function fail(reason: string): never {
  throw new Invalid(reason);
}

function isObject(v: unknown): v is Record<string, unknown> {
  return typeof v === 'object' && v !== null && !Array.isArray(v);
}

function exactKeys(o: Record<string, unknown>, keys: string[], where: string): void {
  const got = Object.keys(o);
  if (got.length !== keys.length || !keys.every((k) => Object.hasOwn(o, k))) fail(`${where}: fields`);
}

function int(v: unknown, min: number, max: number, where: string): number {
  if (typeof v !== 'number' || !Number.isInteger(v) || v < min || v > max) fail(`${where}: number`);
  return v;
}

/** Days since 1970-01-01 for a real calendar day, or fail. */
function day(v: unknown, where: string): number {
  if (typeof v !== 'string' || !isoDay.test(v)) fail(`${where}: date`);
  const ms = Date.parse(`${v}T00:00:00Z`);
  if (Number.isNaN(ms) || new Date(ms).toISOString().slice(0, 10) !== v) fail(`${where}: date`);
  return ms / 86_400_000;
}

function countMap(v: unknown, where: string, settings: boolean): Record<string, number> {
  if (!isObject(v)) fail(`${where}: object`);
  const entries = Object.entries(v);
  if (entries.length > maxKeys) fail(`${where}: too many keys`);
  for (const [k, n] of entries) {
    if (!usageKey.test(k) || k.length > 40) fail(`${where}: key`);
    if (k.startsWith('setting.') !== settings || k === 'app.open') fail(`${where}: key`);
    int(n, 1, maxCount, `${where}.${k}`);
  }
  return v as Record<string, number>;
}

function check(input: unknown, today: number): { report: Report; flags: CommentFlag[] } {
  if (!isObject(input)) fail('not an object');
  for (const k of Object.keys(input)) if (!topLevel.has(k)) fail(`unknown field ${k}`);
  if (input.format !== 1 && input.format !== 2) fail('format');
  // `prefs` is format 2's only addition: required there, refused in format 1.
  for (const k of topLevel) {
    if (k === 'comment') continue;
    const required = k !== 'prefs' || input.format === 2;
    if (required && !Object.hasOwn(input, k)) fail(`missing ${k}`);
    if (!required && Object.hasOwn(input, k)) fail(`unknown field ${k}`);
  }
  if (typeof input.report !== 'string' || !uuid.test(input.report)) fail('report');
  if (input.app !== null && (typeof input.app !== 'string' || !appVersion.test(input.app))) fail('app');
  if (input.platform !== 'android' && input.platform !== 'ios') fail('platform');
  if (typeof input.lang !== 'string' || !language.test(input.lang)) fail('lang');

  const until = day(input.until, 'until');
  // A phone's local day can be ahead of UTC (up to +14 h).
  if (until > today + 1) fail('until: future');
  const since = input.since === null ? null : day(input.since, 'since');
  if (since !== null && (since > until || since < day(earliestSince, 'earliest'))) fail('since');

  if (!isObject(input.sizes)) fail('sizes');
  exactKeys(input.sizes, ['people', 'circles', 'openReconnects'], 'sizes');
  for (const [k, n] of Object.entries(input.sizes)) int(n, 0, maxSize, `sizes.${k}`);

  if (!Array.isArray(input.weeks)) fail('weeks');
  // One week per 7 days from `since`, oldest first; the last one counts the days so far.
  const span = since === null ? -1 : until - since;
  const weekCount = since === null ? 0 : Math.floor(span / 7) + 1;
  if (input.weeks.length !== weekCount) fail('weeks: count');
  input.weeks.forEach((week, i) => {
    const where = `weeks[${i}]`;
    if (!isObject(week)) fail(where);
    exactKeys(week, ['w', 'days', 'of', 'counts'], where);
    if (week.w !== i + 1) fail(`${where}.w`);
    const of = i === weekCount - 1 ? (span % 7) + 1 : 7;
    if (week.of !== of) fail(`${where}.of`);
    int(week.days, 0, of, `${where}.days`);
    countMap(week.counts, `${where}.counts`, false);
  });

  countMap(input.settings, 'settings', true);

  if (!isObject(input.feedback)) fail('feedback');
  for (const [part, rating] of Object.entries(input.feedback)) {
    if (!(feedbackParts as readonly string[]).includes(part)) fail('feedback: part');
    if (!(feedbackRatings as readonly unknown[]).includes(rating)) fail('feedback: rating');
  }

  if (input.format === 2) {
    if (!isObject(input.prefs)) fail('prefs');
    exactKeys(input.prefs, ['appearance', 'colors'], 'prefs');
    if (!(appearances as readonly unknown[]).includes(input.prefs.appearance)) fail('prefs.appearance');
    if (typeof input.prefs.colors !== 'string' || !colorTheme.test(input.prefs.colors)) fail('prefs.colors');
  }

  const report = { ...input } as unknown as Report;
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

/** Validates a parsed report against format 1 or 2. `now` decides how far `until` may be in the future. */
export function validateReport(input: unknown, now: Date): Validation {
  try {
    const today = Math.floor(now.getTime() / 86_400_000);
    return { ok: true, ...check(input, today) };
  } catch (e) {
    if (e instanceof Invalid) return { ok: false, reason: e.message };
    throw e;
  }
}
