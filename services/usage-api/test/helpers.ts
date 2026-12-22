import type { CommentFlag } from '../src/comment';
import type { CrashRow, ReportRow, Store } from '../src/store';
import type { Report } from '../src/validate';

/** The example from usage-report-format.md: the contract both sides follow. */
export function exampleReport(): Record<string, unknown> {
  return {
    format: 2,
    report: '3f6d2c1e-8a4b-4f0e-9a51-2b7d8c9e0f12',
    app: '0.1.0 (1)',
    platform: 'android',
    lang: 'el',
    since: '2026-12-07',
    until: '2026-12-16',
    sizes: { people: 45, circles: 7, openReconnects: 6 },
    weeks: [
      { w: 1, days: 6, of: 7, counts: { 'tab.people': 12, 'interaction.log': 4 } },
      { w: 2, days: 2, of: 3, counts: { 'tab.people': 3 } },
    ],
    settings: { 'setting.language': 1 },
    feedback: { reachOut: 'useful', giftIdeas: 'notTried' },
    prefs: { appearance: 'system', colors: 'sand' },
    comment: 'More reminders please',
  };
}

/** A day after the example's `until`. */
export const exampleNow = new Date('2026-12-17T10:00:00Z');

const b64 = (bytes: ArrayBuffer | Uint8Array): string =>
  btoa(String.fromCharCode(...new Uint8Array(bytes)));

function derInteger(bytes: Uint8Array): number[] {
  let i = 0;
  while (i < bytes.length - 1 && bytes[i] === 0) i++;
  const v = [...bytes.subarray(i)];
  if ((v[0] ?? 0) & 0x80) v.unshift(0);
  return [0x02, v.length, ...v];
}

/** Raw r||s (what WebCrypto makes) to DER (what the phones make). */
export function rawToDer(raw: Uint8Array): Uint8Array {
  const r = derInteger(raw.subarray(0, 32));
  const s = derInteger(raw.subarray(32));
  return Uint8Array.from([0x30, r.length + s.length, ...r, ...s]);
}

/** A per-install key like the phone's, and a signer for request bodies. */
export async function makeInstallKey() {
  const pair = (await crypto.subtle.generateKey({ name: 'ECDSA', namedCurve: 'P-256' }, true, ['sign', 'verify'])) as CryptoKeyPair;
  const publicKey = b64((await crypto.subtle.exportKey('spki', pair.publicKey)) as ArrayBuffer);
  return {
    publicKey,
    async sign(body: Uint8Array): Promise<string> {
      const raw = new Uint8Array(await crypto.subtle.sign({ name: 'ECDSA', hash: 'SHA-256' }, pair.privateKey, body));
      return b64(rawToDer(raw));
    },
  };
}

/** A signed POST like the app sends. */
export async function signedRequest(
  report: unknown,
  key: { publicKey: string; sign(body: Uint8Array): Promise<string> },
  init: { headers?: Record<string, string>; body?: Uint8Array; path?: string } = {},
): Promise<Request> {
  const body = init.body ?? new TextEncoder().encode(JSON.stringify(report));
  return new Request(`https://usage.example${init.path ?? '/v1/reports'}`, {
    method: 'POST',
    body,
    headers: {
      'content-type': 'application/json',
      'x-kinlines-key': key.publicKey,
      'x-kinlines-signature': await key.sign(body),
      ...init.headers,
    },
  });
}

/** In-memory [Store] with the same rules as the D1 one. */
export class MemoryStore implements Store {
  installs = new Map<string, string>();
  rows = new Map<string, { report: Report; flags: CommentFlag[]; today: boolean }>();

  async installKey(report: string) {
    return this.installs.get(report) ?? null;
  }
  async registerInstall(report: string, publicKey: string) {
    if (!this.installs.has(report)) this.installs.set(report, publicKey);
    return this.installs.get(report)!;
  }
  async hasReport(report: string, until: string) {
    return this.rows.has(`${report}/${until}`);
  }
  async rowsToday() {
    return [...this.rows.values()].filter((r) => r.today).length;
  }
  async putReport({ report, flags }: ReportRow) {
    this.rows.set(`${report.report}/${report.until}`, { report, flags, today: true });
  }
  crashes: CrashRow[] = [];
  async crashesToday(report?: string) {
    return this.crashes.filter((c) => report === undefined || c.report.report === report).length;
  }
  async putCrash(row: CrashRow) {
    this.crashes.push(row);
  }
  async deleteExpired() {}
}

/** The example from crash-report-format.md. */
export function exampleCrashReport(): Record<string, unknown> {
  return {
    format: 1,
    report: '3f6d2c1e-8a4b-4f0e-9a51-2b7d8c9e0f12',
    app: '0.1.0 (1)',
    flavor: 'prod',
    platform: 'android',
    os: 'Android 16 (API 36)',
    sent: '2026-12-16',
    problems: [
      {
        type: 'StateError',
        count: 2,
        first: '2026-12-10',
        last: '2026-12-12',
        app: '0.1.0 (1)',
        frames: [
          'kinlines/features/dates/domain/important_date.dart:32 StoredDate.parse',
          'kinlines/features/dates/data/drift_dates_repository.dart:104 DriftDatesRepository.toDomain',
          'dart:_internal',
          'dart:async',
          'package:flutter',
          '?',
        ],
      },
    ],
    comment: 'I was adding a birthday',
  };
}
