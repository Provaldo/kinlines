import { describe, expect, it } from 'vitest';
import { decodeBase64, derToRaw, verifySignature } from '../src/signature';
import { makeInstallKey, rawToDer } from './helpers';

const body = new TextEncoder().encode('{"format":1}');

describe('derToRaw', () => {
  it('round-trips raw r||s, including leading zero bytes and high bits', () => {
    const raw = new Uint8Array(64);
    raw[0] = 0x80; // r needs a 0x00 pad in DER
    raw[33] = 0x01; // s starts with a zero byte
    raw[63] = 0xff;
    expect(derToRaw(rawToDer(raw))).toEqual(raw);
  });

  it.each([
    ['empty', []],
    ['not a sequence', [0x31, 0x06, 0x02, 0x01, 0x01, 0x02, 0x01, 0x01]],
    ['wrong length', [0x30, 0x07, 0x02, 0x01, 0x01, 0x02, 0x01, 0x01]],
    ['trailing byte', [0x30, 0x07, 0x02, 0x01, 0x01, 0x02, 0x01, 0x01, 0x00]],
    ['negative r', [0x30, 0x06, 0x02, 0x01, 0x81, 0x02, 0x01, 0x01]],
    ['non-minimal r', [0x30, 0x07, 0x02, 0x02, 0x00, 0x01, 0x02, 0x01, 0x01]],
    ['r longer than 32 bytes', [0x30, 0x26, 0x02, 0x21, ...Array(33).fill(0x7f), 0x02, 0x01, 0x01]],
  ])('refuses %s', (_, bytes) => {
    expect(derToRaw(Uint8Array.from(bytes))).toBeNull();
  });
});

describe('decodeBase64', () => {
  it('decodes standard base64 and refuses anything else', () => {
    expect(decodeBase64('AQID', 10)).toEqual(Uint8Array.from([1, 2, 3]));
    expect(decodeBase64('AQI', 10)).toBeNull();
    expect(decodeBase64('AQ-_', 10)).toBeNull();
    expect(decodeBase64('', 10)).toBeNull();
    expect(decodeBase64('AQIDBAUG', 3)).toBeNull();
  });
});

describe('verifySignature (T1)', () => {
  it('accepts the install key signing the exact body', async () => {
    const key = await makeInstallKey();
    expect(await verifySignature(key.publicKey, await key.sign(body), body)).toBe(true);
  });

  it('refuses a changed body, another key, or garbage', async () => {
    const key = await makeInstallKey();
    const other = await makeInstallKey();
    const signature = await key.sign(body);
    const changed = new TextEncoder().encode('{"format":2}');
    expect(await verifySignature(key.publicKey, signature, changed)).toBe(false);
    expect(await verifySignature(other.publicKey, signature, body)).toBe(false);
    expect(await verifySignature('AAAA', signature, body)).toBe(false);
    expect(await verifySignature(key.publicKey, 'AAAA', body)).toBe(false);
  });
});
