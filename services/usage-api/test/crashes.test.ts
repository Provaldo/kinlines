import { describe, expect, it } from 'vitest';
import { crashesPerInstallPerDay, maxCrashFrames, maxCrashProblems } from '../src/config';
import { validateCrashReport } from '../src/crashes';
import { handleRequest, type Deps } from '../src/handler';
import { MemoryStore, exampleCrashReport, exampleNow, exampleReport, makeInstallKey, signedRequest } from './helpers';

function deps(store = new MemoryStore()): Deps {
  return { store, now: () => exampleNow };
}

const crash = { path: '/v1/crashes' };

function valid(change: (r: Record<string, any>) => void): boolean {
  const r = exampleCrashReport() as Record<string, any>;
  change(r);
  return validateCrashReport(r, exampleNow).ok;
}

describe('crash report format 1 (crash-report-format.md, F-025 AC7)', () => {
  it('accepts the documented example, with and without comment, app or os', () => {
    expect(valid(() => {})).toBe(true);
    expect(valid((r) => delete r.comment)).toBe(true);
    expect(valid((r) => ((r.app = null), (r.os = null), (r.problems[0].app = null)))).toBe(true);
    expect(valid((r) => (r.platform = 'ios', r.os = 'iOS 18.2', r.flavor = 'dev'))).toBe(true);
    expect(valid((r) => (r.problems[0].frames = []))).toBe(true);
  });

  it('refuses unknown or missing fields', () => {
    expect(valid((r) => (r.device = 'Pixel 8'))).toBe(false);
    expect(valid((r) => (r.problems[0].message = 'Μαρία'))).toBe(false);
    expect(valid((r) => delete r.os)).toBe(false);
    expect(valid((r) => delete r.problems[0].frames)).toBe(false);
  });

  it('refuses anything that could carry user text (BR-CRASH-01)', () => {
    expect(valid((r) => (r.problems[0].type = 'StateError: Maria'))).toBe(false);
    expect(valid((r) => r.problems[0].frames.push('kinlines/a.dart:1 f(Μαρία)'))).toBe(false);
    expect(valid((r) => r.problems[0].frames.push('file:///storage/emulated/0/x.txt'))).toBe(false);
    expect(valid((r) => r.problems[0].frames.push('package:flutter/src/widgets/framework.dart:10'))).toBe(false);
    expect(valid((r) => (r.os = 'Android 16; Pixel 8 Pro'))).toBe(false);
  });

  it('refuses bad numbers, days and sizes', () => {
    expect(valid((r) => (r.problems = []))).toBe(false);
    expect(valid((r) => (r.problems = Array(maxCrashProblems + 1).fill(r.problems[0])))).toBe(false);
    expect(valid((r) => (r.problems[0].frames = Array(maxCrashFrames + 1).fill('?')))).toBe(false);
    expect(valid((r) => (r.problems[0].count = 0))).toBe(false);
    expect(valid((r) => (r.problems[0].first = '2026-12-13'))).toBe(false);
    expect(valid((r) => (r.problems[0].last = '2026-12-17'))).toBe(false);
    expect(valid((r) => (r.sent = '2026-12-19'))).toBe(false);
    expect(valid((r) => (r.sent = '2026-02-30'))).toBe(false);
    expect(valid((r) => (r.comment = 'x'.repeat(2001)))).toBe(false);
    expect(valid((r) => (r.flavor = 'staging'))).toBe(false);
  });
});

describe('POST /v1/crashes (F-025 AC7, threat model T22)', () => {
  it('stores a signed, valid report: 201; the comment is cleaned and flagged', async () => {
    const store = new MemoryStore();
    const key = await makeInstallKey();
    const report: Record<string, unknown> = { ...exampleCrashReport(), comment: "  =HYPERLINK(\"x\")  " };
    const res = await handleRequest(await signedRequest(report, key, crash), deps(store));
    expect(res.status).toBe(201);
    expect(store.crashes).toHaveLength(1);
    expect(store.crashes[0]!.report.comment).toBe('=HYPERLINK("x")');
    expect(store.crashes[0]!.flags).toContain('formula');
    expect(store.installs.get(report.report as string)).toBe(key.publicKey);
    expect(store.rows.size).toBe(0);
  });

  it('shares trust on first use with usage reports', async () => {
    const store = new MemoryStore();
    const key = await makeInstallKey();
    expect((await handleRequest(await signedRequest(exampleReport(), key), deps(store))).status).toBe(201);
    expect((await handleRequest(await signedRequest(exampleCrashReport(), key, crash), deps(store))).status).toBe(201);
    const other = await makeInstallKey();
    expect((await handleRequest(await signedRequest(exampleCrashReport(), other, crash), deps(store))).status).toBe(401);
  });

  it('refuses a changed body, an invalid report, and a usage report sent here', async () => {
    const store = new MemoryStore();
    const key = await makeInstallKey();
    const signed = new TextEncoder().encode(JSON.stringify(exampleCrashReport()));
    const changed = new TextEncoder().encode(JSON.stringify({ ...exampleCrashReport(), sent: '2026-12-15' }));
    const req = await signedRequest(null, key, { ...crash, body: signed });
    const tampered = new Request(req.url, { method: 'POST', headers: req.headers, body: changed });
    expect((await handleRequest(tampered, deps(store))).status).toBe(401);
    const bad = { ...exampleCrashReport(), flavor: 'x' };
    expect((await handleRequest(await signedRequest(bad, key, crash), deps(store))).status).toBe(400);
    expect((await handleRequest(await signedRequest(exampleReport(), key, crash), deps(store))).status).toBe(400);
    expect(store.crashes).toHaveLength(0);
  });

  it(`429 after ${crashesPerInstallPerDay} reports from one install in a day`, async () => {
    const store = new MemoryStore();
    const key = await makeInstallKey();
    for (let i = 0; i < crashesPerInstallPerDay; i++) {
      expect((await handleRequest(await signedRequest(exampleCrashReport(), key, crash), deps(store))).status).toBe(201);
    }
    expect((await handleRequest(await signedRequest(exampleCrashReport(), key, crash), deps(store))).status).toBe(429);
    expect(store.crashes).toHaveLength(crashesPerInstallPerDay);
  });

  it('413 over 16 KB, like usage reports', async () => {
    const key = await makeInstallKey();
    const big = { ...exampleCrashReport(), comment: 'x'.repeat(20_000) };
    expect((await handleRequest(await signedRequest(big, key, crash), deps())).status).toBe(413);
  });
});
