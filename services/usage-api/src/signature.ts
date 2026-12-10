// Per-install ECDSA P-256 signatures (ADR-0024, threat model T1).
// The phone signs the exact body bytes with SHA-256; Android Keystore and iOS give DER
// signatures, WebCrypto verifies the raw r||s form, so DER is converted here.

const base64 = /^[A-Za-z0-9+/]+={0,2}$/u;

/** Strict standard base64 to bytes, or null. */
export function decodeBase64(text: string, maxBytes: number): Uint8Array | null {
  if (text.length === 0 || text.length % 4 !== 0 || text.length > Math.ceil(maxBytes / 3) * 4) return null;
  if (!base64.test(text)) return null;
  try {
    return Uint8Array.from(atob(text), (c) => c.charCodeAt(0));
  } catch {
    return null;
  }
}

/** One DER INTEGER as a 32-byte big-endian number, or null. */
function readInteger(der: Uint8Array, at: number): { value: Uint8Array; next: number } | null {
  if (der[at] !== 0x02) return null;
  const length = der[at + 1];
  if (length === undefined || length < 1 || length > 33) return null;
  const start = at + 2;
  const end = start + length;
  if (end > der.length) return null;
  let bytes = der.subarray(start, end);
  const first = bytes[0] ?? 0;
  if (first & 0x80) return null; // negative
  if (first === 0 && bytes.length > 1 && !((bytes[1] ?? 0) & 0x80)) return null; // non-minimal
  if (first === 0 && bytes.length > 1) bytes = bytes.subarray(1);
  if (bytes.length > 32) return null;
  const value = new Uint8Array(32);
  value.set(bytes, 32 - bytes.length);
  return { value, next: end };
}

/** DER `SEQUENCE { INTEGER r, INTEGER s }` to raw 64-byte r||s, or null if not strict DER. */
export function derToRaw(der: Uint8Array): Uint8Array | null {
  if (der.length < 8 || der.length > 72 || der[0] !== 0x30 || der[1] !== der.length - 2) return null;
  const r = readInteger(der, 2);
  if (!r) return null;
  const s = readInteger(der, r.next);
  if (!s || s.next !== der.length) return null;
  const raw = new Uint8Array(64);
  raw.set(r.value, 0);
  raw.set(s.value, 32);
  return raw;
}

/** True when `signatureB64` (DER) is a valid signature of `body` by the SPKI key `keyB64`. */
export async function verifySignature(keyB64: string, signatureB64: string, body: Uint8Array): Promise<boolean> {
  const spki = decodeBase64(keyB64, 128);
  const der = decodeBase64(signatureB64, 72);
  const raw = der && derToRaw(der);
  if (!spki || !raw) return false;
  try {
    const key = await crypto.subtle.importKey('spki', spki, { name: 'ECDSA', namedCurve: 'P-256' }, false, ['verify']);
    return await crypto.subtle.verify({ name: 'ECDSA', hash: 'SHA-256' }, key, raw, body);
  } catch {
    return false;
  }
}
