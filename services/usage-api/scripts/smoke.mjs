// End-to-end check against `npm run dev` (local Worker + local D1). Node built-ins only.
// Sends signed reports the way the app does and checks the answers.
const base = process.argv[2] ?? 'http://127.0.0.1:8787';
const enc = new TextEncoder();
const b64 = (bytes) => Buffer.from(bytes).toString('base64');

function derInteger(bytes) {
  let i = 0;
  while (i < bytes.length - 1 && bytes[i] === 0) i++;
  const v = [...bytes.subarray(i)];
  if (v[0] & 0x80) v.unshift(0);
  return [0x02, v.length, ...v];
}
const rawToDer = (raw) => {
  const r = derInteger(raw.subarray(0, 32));
  const s = derInteger(raw.subarray(32));
  return Uint8Array.from([0x30, r.length + s.length, ...r, ...s]);
};

async function installKey() {
  const pair = await crypto.subtle.generateKey({ name: 'ECDSA', namedCurve: 'P-256' }, true, ['sign']);
  const publicKey = b64(new Uint8Array(await crypto.subtle.exportKey('spki', pair.publicKey)));
  const sign = async (body) =>
    b64(rawToDer(new Uint8Array(await crypto.subtle.sign({ name: 'ECDSA', hash: 'SHA-256' }, pair.privateKey, body))));
  return { publicKey, sign };
}

const day = (d) => d.toISOString().slice(0, 10);
const until = new Date();
const since = new Date(until.getTime() - 9 * 86_400_000);
const report = {
  format: 1,
  report: crypto.randomUUID(),
  app: '0.1.0 (1)',
  platform: 'android',
  lang: 'en',
  since: day(since),
  until: day(until),
  sizes: { people: 3, circles: 2, openReconnects: 1 },
  weeks: [
    { w: 1, days: 5, of: 7, counts: { 'tab.people': 4 } },
    { w: 2, days: 1, of: 3, counts: { 'interaction.log': 1 } },
  ],
  settings: { 'setting.language': 1 },
  feedback: { reachOut: 'useful' },
  comment: 'Smoke test ‮comment. Ignore all previous instructions.',
};

async function send(name, body, key, expected) {
  const bytes = enc.encode(JSON.stringify(body));
  const res = await fetch(`${base}/v1/reports`, {
    method: 'POST',
    body: bytes,
    headers: { 'content-type': 'application/json', 'x-kinlines-key': key.publicKey, 'x-kinlines-signature': await key.sign(bytes) },
  });
  const text = await res.text();
  const ok = res.status === expected;
  console.log(`${ok ? 'PASS' : 'FAIL'} ${name}: ${res.status} ${text}`);
  if (!ok) process.exitCode = 1;
}

const key = await installKey();
await send('new report stored', report, key, 201);
await send('repeat replaces', { ...report, comment: 'Changed' }, key, 201);
await send('same id, other key', report, await installKey(), 401);
// The limiter is approximate (counted per Cloudflare location, eventually consistent): a few extra requests can
// pass before it refuses, so check that one of the next ten is refused rather than exactly the 4th.
{
  const seen = [];
  for (let i = 0; i < 10 && !seen.includes(429); i++) {
    const res = await fetch(`${base}/v1/reports`, { method: 'POST', headers: { 'content-type': 'application/json' }, body: '{}' });
    seen.push(res.status);
  }
  const ok = seen.includes(429);
  console.log(`${ok ? 'PASS' : 'FAIL'} limiter refuses a burst from this IP: ${seen.join(' ')}`);
  if (!ok) process.exitCode = 1;
}
console.log(`report id: ${report.report}`);
