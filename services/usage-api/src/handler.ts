// POST /v1/reports (usage-report-format.md, "How it is sent") and POST /v1/crashes
// (crash-report-format.md). Cheap checks first.
// Nothing here logs or stores the body, the comment or the IP (T6, T7).
import { crashesPerInstallPerDay, dailyInsertCap, invalidMessage, maxBodyBytes } from './config';
import { validateCrashReport } from './crashes';
import { verifySignature } from './signature';
import type { Store } from './store';
import { validateReport } from './validate';

export interface Limiter {
  limit(options: { key: string }): Promise<{ success: boolean }>;
}

export interface Deps {
  store: Store;
  limiter?: Limiter;
  now?: () => Date;
}

const headers = {
  'content-type': 'application/json; charset=utf-8',
  'cache-control': 'no-store',
  'x-content-type-options': 'nosniff',
};

function answer(status: number, code?: string): Response {
  const body =
    code === undefined ? null : JSON.stringify(code === 'invalid' ? { code, message: invalidMessage } : { code });
  return new Response(body, { status, headers });
}

/** The body, or null when it is larger than [maxBodyBytes]. */
async function readCapped(request: Request): Promise<Uint8Array | null> {
  const declared = Number(request.headers.get('content-length') ?? '0');
  if (declared > maxBodyBytes) return null;
  if (!request.body) return new Uint8Array();
  const reader = request.body.getReader();
  const chunks: Uint8Array[] = [];
  let size = 0;
  for (;;) {
    const { done, value } = await reader.read();
    if (done) break;
    size += value.byteLength;
    if (size > maxBodyBytes) {
      await reader.cancel();
      return null;
    }
    chunks.push(value);
  }
  const body = new Uint8Array(size);
  let at = 0;
  for (const c of chunks) {
    body.set(c, at);
    at += c.byteLength;
  }
  return body;
}

export async function handleRequest(request: Request, deps: Deps): Promise<Response> {
  const url = new URL(request.url);
  const crashes = url.pathname === '/v1/crashes';
  if (url.pathname !== '/v1/reports' && !crashes) return answer(404, 'not_found');
  if (request.method !== 'POST') return new Response(null, { status: 405, headers: { ...headers, allow: 'POST' } });

  if (deps.limiter) {
    const ip = request.headers.get('cf-connecting-ip') ?? 'unknown';
    if (!(await deps.limiter.limit({ key: ip })).success) return answer(429, 'rate_limited');
  }

  const type = request.headers.get('content-type') ?? '';
  if (!/^application\/json(\s*;\s*charset=utf-8)?$/iu.test(type.trim())) return answer(400, 'invalid');
  // X-Circles-* is the name before ADR-0026; builds made before the rename still send it.
  // TODO(ADR-0026): drop the fallback once no install sends the old names.
  const key = request.headers.get('x-kinlines-key') ?? request.headers.get('x-circles-key');
  const signature = request.headers.get('x-kinlines-signature') ?? request.headers.get('x-circles-signature');
  if (!key || !signature) return answer(401, 'bad_signature');

  const body = await readCapped(request);
  if (body === null) return answer(413, 'too_large');

  let parsed: unknown;
  try {
    parsed = JSON.parse(new TextDecoder('utf-8', { fatal: true, ignoreBOM: false }).decode(body));
  } catch {
    return answer(400, 'invalid');
  }
  const now = deps.now?.() ?? new Date();
  if (crashes) return putCrash(parsed, now, key, signature, body, deps);
  const result = validateReport(parsed, now);
  if (!result.ok) return answer(400, 'invalid');

  if (!(await verifySignature(key, signature, body))) return answer(401, 'bad_signature');

  const { report, flags } = result;
  const known = await deps.store.installKey(report.report);
  if (known !== null && known !== key) return answer(401, 'bad_signature');

  // The cap counts new rows only: a repeat of the same (report, until) replaces and is always allowed.
  if (!(await deps.store.hasReport(report.report, report.until)) && (await deps.store.rowsToday()) >= dailyInsertCap) {
    return answer(429, 'rate_limited');
  }
  if (known === null && (await deps.store.registerInstall(report.report, key)) !== key) {
    return answer(401, 'bad_signature'); // another key won a race for this id
  }

  await deps.store.putReport({ report, flags });
  return answer(201);
}

/** POST /v1/crashes after the shared checks: validate, verify, trust on first use, caps, insert. */
async function putCrash(
  parsed: unknown,
  now: Date,
  key: string,
  signature: string,
  body: Uint8Array,
  deps: Deps,
): Promise<Response> {
  const result = validateCrashReport(parsed, now);
  if (!result.ok) return answer(400, 'invalid');
  if (!(await verifySignature(key, signature, body))) return answer(401, 'bad_signature');

  const { report, flags } = result;
  const known = await deps.store.installKey(report.report);
  if (known !== null && known !== key) return answer(401, 'bad_signature');
  if (
    (await deps.store.crashesToday()) >= dailyInsertCap ||
    (await deps.store.crashesToday(report.report)) >= crashesPerInstallPerDay
  ) {
    return answer(429, 'rate_limited');
  }
  if (known === null && (await deps.store.registerInstall(report.report, key)) !== key) {
    return answer(401, 'bad_signature'); // another key won a race for this id
  }
  await deps.store.putCrash({ report, flags });
  return answer(201);
}
