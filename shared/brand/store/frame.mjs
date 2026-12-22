// App Store images: each raw simulator screenshot inside a phone frame, under a headline and a subtitle,
// on a soft brand background. Node built-ins only; rendered by headless Chrome or Edge like generate.mjs.
//
//   node shared/brand/store/frame.mjs                 # every language in captions.json
//   node shared/brand/store/frame.mjs en 01-reach-out # one language, one screenshot (for trying a design)
//
// Reads  shared/brand/store/screenshots/ios/<lang>/<name>.png (1206 x 2622, from the ios-screenshots workflow)
// Writes shared/brand/store/screenshots/ios/<lang>/framed/<name>.png (1206 x 2622, opaque, for App Store Connect)
import { execFileSync } from 'node:child_process';
import { existsSync, mkdirSync, mkdtempSync, readFileSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { deflateSync } from 'node:zlib';

const here = dirname(fileURLToPath(import.meta.url));
const repo = resolve(here, '../../..');
const shots = join(here, 'screenshots/ios');
const captions = JSON.parse(readFileSync(join(here, 'captions.json'), 'utf8'));
const manrope = readFileSync(join(repo, 'apps/flutter/assets/fonts/manrope/Manrope-Variable.ttf')).toString('base64');

// App Store Connect, iPhone 6.3" (Dec 2026): 1206 x 2622.
const W = 1206;
const H = 2622;

const esc = (s) => s.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');

/** One framed image as SVG. `lines` and `sub` are the headline lines and the subtitle lines. */
function frameSvg({ png, lines, sub }) {
  const ink = '#16182B';
  const subInk = '#4A4F6A';
  // Phone: the screen keeps the screenshot's aspect ratio and runs off the bottom edge.
  const pw = 1000; // phone body width
  const bezel = 22;
  const sw = pw - 2 * bezel; // screen width
  const sh = Math.round(sw * (2622 / 1206));
  const px = (W - pw) / 2;
  const headSize = 104;
  const subSize = 46;
  const top = 190;
  const headEnd = top + (lines.length - 1) * headSize * 1.08;
  const subTop = headEnd + 96;
  const py = Math.round(subTop + (sub.length - 1) * subSize * 1.3 + 110);
  const sx = px + bezel;
  const sy = py + bezel;
  const r = 150; // phone corner
  const sr = r - bezel; // screen corner
  return `<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="${W}" height="${H}" viewBox="0 0 ${W} ${H}">`
    + `<defs><style>@font-face{font-family:Manrope;src:url(data:font/ttf;base64,${manrope}) format('truetype');font-weight:200 800;}</style>`
    + `<linearGradient id="bg" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#F4F3FC"/><stop offset="1" stop-color="#E4E7F6"/></linearGradient>`
    + `<radialGradient id="glowA" cx="0.5" cy="0.5" r="0.5"><stop offset="0" stop-color="#6D52E0" stop-opacity="0.22"/><stop offset="1" stop-color="#6D52E0" stop-opacity="0"/></radialGradient>`
    + `<radialGradient id="glowB" cx="0.5" cy="0.5" r="0.5"><stop offset="0" stop-color="#3566DB" stop-opacity="0.20"/><stop offset="1" stop-color="#3566DB" stop-opacity="0"/></radialGradient>`
    + `<linearGradient id="rim" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#4A4D5C"/><stop offset="0.5" stop-color="#22242E"/><stop offset="1" stop-color="#3A3D4A"/></linearGradient>`
    + `<filter id="shadow" x="-20%" y="-10%" width="140%" height="130%"><feGaussianBlur stdDeviation="40"/></filter>`
    + `<clipPath id="screen"><rect x="${sx}" y="${sy}" width="${sw}" height="${sh}" rx="${sr}"/></clipPath>`
    + `</defs>`
    + `<rect width="${W}" height="${H}" fill="url(#bg)"/>`
    + `<circle cx="${W * 0.95}" cy="${py + 260}" r="700" fill="url(#glowA)"/>`
    + `<circle cx="${W * 0.05}" cy="${H - 300}" r="760" fill="url(#glowB)"/>`
    + lines.map((l, i) => `<text x="${W / 2}" y="${top + i * headSize * 1.08}" text-anchor="middle" font-family="Manrope" font-weight="800" font-size="${headSize}" letter-spacing="-2" fill="${ink}">${esc(l)}</text>`).join('')
    + sub.map((l, i) => `<text x="${W / 2}" y="${subTop + i * subSize * 1.3}" text-anchor="middle" font-family="Manrope" font-weight="500" font-size="${subSize}" fill="${subInk}">${esc(l)}</text>`).join('')
    + `<rect x="${px + 30}" y="${py + 60}" width="${pw - 60}" height="${H}" rx="${r}" fill="#1B1D3A" opacity="0.35" filter="url(#shadow)"/>`
    + `<rect x="${px}" y="${py}" width="${pw}" height="${sh + 2 * bezel}" rx="${r}" fill="url(#rim)"/>`
    + `<rect x="${px + 6}" y="${py + 6}" width="${pw - 12}" height="${sh + 2 * bezel - 12}" rx="${r - 6}" fill="#0B0C10"/>`
    + `<image x="${sx}" y="${sy}" width="${sw}" height="${sh}" preserveAspectRatio="xMidYMid slice" clip-path="url(#screen)" xlink:href="data:image/png;base64,${png}"/>`
    // Dynamic Island, in iPhone Pro proportions (125 x 37 pt, 11 pt from the top, on a 402 pt wide screen).
    + `<rect x="${W / 2 - (sw * 0.311) / 2}" y="${sy + sw * 0.027}" width="${sw * 0.311}" height="${sw * 0.092}" rx="${sw * 0.046}" fill="#000"/>`
    + `</svg>`;
}

// ---- Jobs -------------------------------------------------------------------------------------
const [onlyLang, onlyName] = process.argv.slice(2);
const jobs = [];
for (const [lang, items] of Object.entries(captions)) {
  if (onlyLang && lang !== onlyLang) continue;
  for (const [name, c] of Object.entries(items)) {
    if (onlyName && name !== onlyName) continue;
    const src = join(shots, lang, `${name}.png`);
    if (!existsSync(src)) { console.warn(`skip ${lang}/${name}: no ${src}`); continue; }
    jobs.push({
      out: join(shots, lang, 'framed', `${name}.png`),
      svg: frameSvg({ png: readFileSync(src).toString('base64'), lines: c.title, sub: c.subtitle }),
    });
  }
}
if (!jobs.length) throw new Error('Nothing to frame.');

// ---- Render (same approach as generate.mjs) ---------------------------------------------------
function findBrowser() {
  const c = [
    process.env.CHROME,
    'C:/Program Files/Google/Chrome/Application/chrome.exe',
    'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe',
    '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',
    '/usr/bin/google-chrome',
    '/usr/bin/chromium',
  ].filter(Boolean);
  const hit = c.find((p) => existsSync(p));
  if (!hit) throw new Error('No Chrome/Edge found; set CHROME to its path.');
  return hit;
}

const work = mkdtempSync(join(tmpdir(), 'kinlines-frames-'));
function render(svg) {
  const page = `<!doctype html><meta charset="utf-8"><body><pre id="out"></pre><script>
(async () => {
  const svg = ${JSON.stringify(svg)};
  const img = new Image();
  img.src = URL.createObjectURL(new Blob([svg], { type: 'image/svg+xml' }));
  await img.decode();
  await document.fonts.ready;
  const c = document.createElement('canvas'); c.width = ${W}; c.height = ${H};
  const x = c.getContext('2d'); x.drawImage(img, 0, 0, ${W}, ${H});
  const px = x.getImageData(0, 0, ${W}, ${H}).data;
  let bin = ''; for (let i = 0; i < px.length; i += 0x8000) bin += String.fromCharCode.apply(null, px.subarray(i, i + 0x8000));
  document.getElementById('out').textContent = 'BEGIN' + btoa(bin) + 'END';
})();
</script>`;
  const pagePath = join(work, 'render.html');
  writeFileSync(pagePath, page);
  const dom = execFileSync(findBrowser(), [
    '--headless=new', '--disable-gpu', '--no-first-run', '--no-default-browser-check',
    `--user-data-dir=${join(work, 'profile')}`, '--virtual-time-budget=60000', '--dump-dom', pathToFileURL(pagePath).href,
  ], { maxBuffer: 1 << 30, encoding: 'utf8' });
  const m = dom.match(/<pre id="out">BEGIN([A-Za-z0-9+/=]+)END<\/pre>/);
  if (!m) throw new Error('Rendering failed: no output from the browser.');
  return Buffer.from(m[1], 'base64');
}

const crcTable = new Uint32Array(256).map((_, n) => { let c = n; for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1; return c >>> 0; });
const crc32 = (buf) => { let c = 0xffffffff; for (const b of buf) c = crcTable[(c ^ b) & 0xff] ^ (c >>> 8); return (c ^ 0xffffffff) >>> 0; };
function chunk(type, data) {
  const len = Buffer.alloc(4); len.writeUInt32BE(data.length);
  const td = Buffer.concat([Buffer.from(type, 'ascii'), data]);
  const crc = Buffer.alloc(4); crc.writeUInt32BE(crc32(td));
  return Buffer.concat([len, td, crc]);
}
/** Opaque RGB PNG (the App Store refuses alpha). */
function png(rgba, w, h) {
  const raw = Buffer.alloc(h * (w * 3 + 1));
  for (let y = 0; y < h; y++) {
    const row = y * (w * 3 + 1);
    for (let x = 0; x < w; x++) for (let c = 0; c < 3; c++) raw[row + 1 + x * 3 + c] = rgba[(y * w + x) * 4 + c];
  }
  const ihdr = Buffer.alloc(13);
  ihdr.writeUInt32BE(w, 0); ihdr.writeUInt32BE(h, 4); ihdr[8] = 8; ihdr[9] = 2;
  return Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk('IHDR', ihdr), chunk('IDAT', deflateSync(raw, { level: 9 })), chunk('IEND', Buffer.alloc(0))]);
}

for (const j of jobs) {
  mkdirSync(dirname(j.out), { recursive: true });
  writeFileSync(j.out, png(render(j.svg), W, H));
  console.log(`framed ${j.out}`);
}
