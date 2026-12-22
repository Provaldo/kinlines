// Kinlines mark and app icons (direction H, "Many threads"). Node built-ins only.
//
//   node shared/brand/generate.mjs            # SVGs in shared/brand + all PNG icons
//   node shared/brand/generate.mjs --svg-only # just the SVGs
//
// PNGs are rendered by headless Chrome (or Edge) from the SVGs and encoded here, so no image
// package is needed. iOS icons are written as opaque RGB (the App Store refuses alpha).
import { execFileSync } from 'node:child_process';
import { existsSync, mkdirSync, mkdtempSync, readFileSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { deflateSync, inflateSync } from 'node:zlib';

const here = dirname(fileURLToPath(import.meta.url));
const repo = resolve(here, '../..');
const app = join(repo, 'apps/flutter');

// ---- The mark ---------------------------------------------------------------------------------
// Settings chosen on the design canvas (H): 18 strands, 1.25 twists, crown ±76°.
const STRANDS = 18;
const TWISTS = 1.25;
const SPREAD = 76;
const WEIGHT = 4; // a little bolder than the canvas (3.5) so the icon holds at small sizes

export const palette = {
  dark: { bg: '#0E0F18', mist: '#6F6BFF', c: ['#9B5CFF', '#2E7BFF', '#FF3355'] },
  light: { c: ['#7417E6', '#0A4FE0', '#E0102F'] },
  knots: [
    { x: 256, y: 372, dark: '#6F6BFF', light: '#3F3FE0' },
    { x: 252, y: 316, dark: '#FF44AA', light: '#D81B7A' },
    { x: 260, y: 262, dark: '#C34DFF', light: '#9B1FCC' },
  ],
};

function geometry() {
  const N = STRANDS;
  const rnd = (i, s) => { const x = Math.sin(i * 127.1 + s * 311.7) * 43758.5453; return x - Math.floor(x); };
  const f = (v) => v.toFixed(1);
  const line = (pts) => 'M' + pts.map((p) => f(p[0]) + ' ' + f(p[1])).join(' L');
  const groups = [{ s: '', d: '' }, { s: '', d: '' }, { s: '', d: '' }];
  const yT0 = 404, yT1 = 228, A = 26;
  const k = (2 * Math.PI * TWISTS) / (yT0 - yT1);
  const trunkX = (i, y) => 256 + A * (0.55 + 0.45 * rnd(i, 3)) * Math.sin((2 * Math.PI * i) / N + k * (yT0 - y));
  const tops = [];
  for (let i = 0; i < N; i++) {
    const x0 = 24 + 464 * ((i + 0.5) / N) + (rnd(i, 1) - 0.5) * 18;
    const pts = [];
    for (let y = 546; y > yT0; y -= 6) {
      const u = (546 - y) / (546 - yT0);
      const e = u * u * (3 - 2 * u);
      pts.push([x0 + (trunkX(i, yT0) - x0) * e, y]);
    }
    for (let y = yT0; y >= yT1; y -= 4) pts.push([trunkX(i, y), y]);
    groups[i % 3].s += line(pts);
    tops.push({ i, x: trunkX(i, yT1) });
  }
  tops.sort((a, b) => a.x - b.x);
  const bez = (S, C, T, s) => [0, 1].map((j) => (1 - s) * (1 - s) * S[j] + 2 * (1 - s) * s * C[j] + s * s * T[j]);
  const forks = [];
  tops.forEach((t, r) => {
    const i = t.i;
    const th = ((-SPREAD + (2 * SPREAD * r) / (N - 1) + (rnd(i, 5) - 0.5) * 8) * Math.PI) / 180;
    const R = 205 + rnd(i, 7) * 55;
    const S = [t.x, yT1];
    const T = [256 + R * Math.sin(th) * 1.08, 262 - R * Math.cos(th)];
    const C = [S[0] + (T[0] - S[0]) * 0.12, S[1] - (S[1] - T[1]) * 0.72];
    const solid = [], dotted = [];
    for (let n = 0; n <= 8; n++) solid.push(bez(S, C, T, (0.36 * n) / 8));
    for (let n = 0; n <= 16; n++) dotted.push(bez(S, C, T, 0.36 + (0.64 * n) / 16));
    groups[i % 3].s += line(solid);
    groups[i % 3].d += line(dotted);
    const P = bez(S, C, T, 0.52);
    const side = r % 2 === 0 ? -1 : 1;
    const th2 = th + side * (0.32 + rnd(i, 9) * 0.2);
    const L = R * (0.42 + rnd(i, 11) * 0.2);
    const T2 = [P[0] + L * Math.sin(th2), P[1] - L * Math.cos(th2)];
    const C2 = [P[0] + L * 0.45 * Math.sin(th), P[1] - L * 0.45 * Math.cos(th)];
    const twig = [];
    for (let n = 0; n <= 10; n++) twig.push(bez(P, C2, T2, n / 10));
    groups[i % 3].d += line(twig);
    if (forks.length < 3 && r % Math.floor(N / 3) === 1) forks.push(P.map(Math.round));
  });
  return { groups, forks };
}

const geo = geometry();

/** The mark in 512 space: threads, glow, knots. `mode`: dark | light | mono. */
function mark(mode) {
  const w = WEIGHT, dw = w * 1.4, gw = w * 4, dash = `0 ${(w * 3).toFixed(1)}`;
  const color = (i) => (mode === 'mono' ? '#FFFFFF' : palette[mode === 'light' ? 'light' : 'dark'].c[i]);
  const g = geo.groups;
  let out = '';
  if (mode === 'dark') {
    out += `<circle cx="256" cy="318" r="190" fill="url(#mist)"/>`;
    for (let i = 0; i < 3; i++) out += `<path d="${g[i].s}" stroke="${color(i)}" stroke-width="${gw}" opacity="0.14"/>`;
  }
  for (let i = 0; i < 3; i++) out += `<path d="${g[i].d}" stroke="${color(i)}" stroke-width="${dw}" stroke-dasharray="${dash}"/>`;
  for (let i = 2; i >= 0; i--) out += `<path d="${g[i].s}" stroke="${color(i)}" stroke-width="${w}"/>`;
  let lights = '';
  for (const k of palette.knots) {
    if (mode === 'dark') {
      lights += `<circle cx="${k.x}" cy="${k.y}" r="20" fill="${k.dark}" opacity="0.2"/>`;
      lights += `<circle cx="${k.x}" cy="${k.y}" r="12" fill="${k.dark}" opacity="0.45"/>`;
      lights += `<circle cx="${k.x}" cy="${k.y}" r="5.5" fill="#FFFFFF"/>`;
    } else if (mode === 'light') {
      lights += `<circle cx="${k.x}" cy="${k.y}" r="12" fill="${k.light}" opacity="0.3"/>`;
      lights += `<circle cx="${k.x}" cy="${k.y}" r="5.5" fill="${k.light}"/>`;
    } else {
      lights += `<circle cx="${k.x}" cy="${k.y}" r="9" fill="#FFFFFF"/>`;
    }
  }
  if (mode === 'dark') for (const [x, y] of geo.forks) lights += `<circle cx="${x}" cy="${y}" r="3.5" fill="#FFFFFF" opacity="0.9"/>`;
  return `<g fill="none" stroke-linecap="round" stroke-linejoin="round">${out}</g><g stroke="none">${lights}</g>`;
}

const mistDef = `<radialGradient id="mist" cx="256" cy="318" r="190" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="${palette.dark.mist}" stop-opacity="0.30"/><stop offset="1" stop-color="${palette.dark.mist}" stop-opacity="0"/></radialGradient>`;
const devBadge = `<g><rect x="181" y="400" width="150" height="58" rx="29" fill="#FFFFFF"/><text x="256" y="441" text-anchor="middle" font-family="Arial, Helvetica, sans-serif" font-weight="700" font-size="38" fill="#12131C">DEV</text></g>`;

/** Square 512 icon. rounded: transparent corners (legacy Android, web); else opaque (iOS, stores). */
function iconSvg({ rounded = false, dev = false } = {}) {
  const tile = rounded ? `<rect width="512" height="512" rx="112" fill="${palette.dark.bg}"/>` : `<rect width="512" height="512" fill="${palette.dark.bg}"/>`;
  const clip = rounded ? `<clipPath id="tile"><rect width="512" height="512" rx="112"/></clipPath>` : `<clipPath id="tile"><rect width="512" height="512"/></clipPath>`;
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512" width="512" height="512"><defs>${mistDef}${clip}</defs>${tile}<g clip-path="url(#tile)">${mark('dark')}</g>${dev ? devBadge : ''}</svg>`;
}

/** Android adaptive layer: 108 dp canvas, the 512 tile drawn over the middle 76 dp (the visible area is 72). */
function adaptiveSvg(mode, { dev = false } = {}) {
  const s = 76 / 512;
  const badge = dev ? devBadge : '';
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 108 108" width="108" height="108"><defs>${mode === 'dark' ? mistDef : ''}</defs><g transform="translate(54 54) scale(${s.toFixed(5)}) translate(-256 -256)">${mark(mode)}${mode === 'mono' ? '' : badge}</g></svg>`;
}

/** The mark alone on transparent, for light backgrounds (docs, website, store graphics). */
function lightMarkSvg() {
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512" width="512" height="512"><defs><clipPath id="tile"><rect width="512" height="512"/></clipPath></defs><g clip-path="url(#tile)">${mark('light')}</g></svg>`;
}

const svgs = {
  'kinlines-icon.svg': iconSvg(),
  'kinlines-icon-rounded.svg': iconSvg({ rounded: true }),
  'kinlines-icon-dev.svg': iconSvg({ rounded: true, dev: true }),
  'kinlines-adaptive-foreground.svg': adaptiveSvg('dark'),
  'kinlines-adaptive-foreground-dev.svg': adaptiveSvg('dark', { dev: true }),
  'kinlines-adaptive-monochrome.svg': adaptiveSvg('mono'),
  'kinlines-mark-light.svg': lightMarkSvg(),
};
for (const [name, svg] of Object.entries(svgs)) writeFileSync(join(here, name), svg + '\n');
console.log(`SVGs: ${Object.keys(svgs).length} written to shared/brand`);
if (process.argv.includes('--svg-only')) process.exit(0);

// ---- Store graphics (M9, docs/product/store-listing.md) ---------------------------------------
// Rendered to PNG only (the feature graphic embeds the app's font, Manrope, OFL).
const manrope = readFileSync(join(app, 'assets/fonts/manrope/Manrope-Variable.ttf')).toString('base64');
const W = 1024, H = 500;
/** Play feature graphic: the mark on the left, name and tagline on the right. */
function featureGraphicSvg() {
  const s = 0.98;
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${W} ${H}" width="${W}" height="${H}"><defs>${mistDef}`
    + `<clipPath id="fg"><rect width="${W}" height="${H}"/></clipPath>`
    + `<style>@font-face{font-family:Manrope;src:url(data:font/ttf;base64,${manrope}) format('truetype');font-weight:200 800;}</style></defs>`
    + `<rect width="${W}" height="${H}" fill="${palette.dark.bg}"/>`
    + `<g clip-path="url(#fg)"><g transform="translate(20 -2) scale(${s})">${mark('dark')}</g></g>`
    + `<text x="545" y="236" font-family="Manrope" font-weight="800" font-size="96" fill="#FFFFFF" letter-spacing="-1">Kinlines</text>`
    + `<text x="549" y="296" font-family="Manrope" font-weight="500" font-size="34" fill="#C9C6E8">Keep your lifelines strong.</text>`
    + `</svg>`;
}

/**
 * App Store creative asset, universal 16:9 (5244 x 2950): the product page header and, with "Use header asset in
 * search results", the search result too. Apple crops it per device, so the mark, name and tagline stay inside the art
 * safe area (1402 x 962 at 1921, 660); outside it only atmosphere: brand glows and the threads, large and faint.
 */
const UW = 5244, UH = 2950;
function appStoreUniversalSvg() {
  const safe = { x: 1921, y: 660, w: 1402, h: 962 };
  const cx = safe.x + safe.w / 2;
  const ms = 1.12; // the mark, 512 units -> ~573 px
  const glow = (id, c, o) => `<radialGradient id="${id}" cx="0.5" cy="0.5" r="0.5"><stop offset="0" stop-color="${c}" stop-opacity="${o}"/><stop offset="1" stop-color="${c}" stop-opacity="0"/></radialGradient>`;
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${UW} ${UH}" width="${UW}" height="${UH}"><defs>${mistDef}`
    + glow('gP', palette.dark.c[0], 0.30) + glow('gB', palette.dark.c[1], 0.26) + glow('gR', palette.dark.c[2], 0.16) + glow('gM', palette.dark.mist, 0.30)
    + `<clipPath id="ua"><rect width="${UW}" height="${UH}"/></clipPath>`
    + `<style>@font-face{font-family:Manrope;src:url(data:font/ttf;base64,${manrope}) format('truetype');font-weight:200 800;}</style></defs>`
    + `<rect width="${UW}" height="${UH}" fill="${palette.dark.bg}"/>`
    + `<g clip-path="url(#ua)">`
    + `<circle cx="${UW * 0.18}" cy="${UH * 0.30}" r="1900" fill="url(#gP)"/>`
    + `<circle cx="${UW * 0.84}" cy="${UH * 0.62}" r="2000" fill="url(#gB)"/>`
    + `<circle cx="${UW * 0.55}" cy="${UH * 1.05}" r="1500" fill="url(#gR)"/>`
    + `<circle cx="${cx}" cy="${safe.y + 330}" r="900" fill="url(#gM)"/>`
    // The threads again, eight times larger and faint, rising from below the safe area across the canvas.
    + `<g opacity="0.10" transform="translate(${cx} ${UH * 0.62}) scale(8) translate(-256 -330)">${mark('dark')}</g>`
    + `</g>`
    + `<g transform="translate(${cx} ${safe.y + 6}) scale(${ms}) translate(-256 0)">${mark('dark')}</g>`
    + `<text x="${cx}" y="${safe.y + 780}" text-anchor="middle" font-family="Manrope" font-weight="800" font-size="168" fill="#FFFFFF" letter-spacing="-2">Kinlines</text>`
    + `<text x="${cx}" y="${safe.y + 900}" text-anchor="middle" font-family="Manrope" font-weight="500" font-size="64" fill="#C9C6E8">Keep your lifelines strong.</text>`
    + `</svg>`;
}

// ---- PNG rendering ----------------------------------------------------------------------------
const jobs = []; // { out, svg, size | w + h, opaque }
const androidRes = (flavor) => join(app, `android/app/src/${flavor}/res`);
const densities = { mdpi: 1, hdpi: 1.5, xhdpi: 2, xxhdpi: 3, xxxhdpi: 4 };
for (const [d, m] of Object.entries(densities)) {
  jobs.push({ out: join(androidRes('main'), `mipmap-${d}/ic_launcher.png`), svg: svgs['kinlines-icon-rounded.svg'], size: 48 * m });
  jobs.push({ out: join(androidRes('main'), `mipmap-${d}/ic_launcher_foreground.png`), svg: svgs['kinlines-adaptive-foreground.svg'], size: 108 * m });
  jobs.push({ out: join(androidRes('main'), `mipmap-${d}/ic_launcher_monochrome.png`), svg: svgs['kinlines-adaptive-monochrome.svg'], size: 108 * m });
  jobs.push({ out: join(androidRes('dev'), `mipmap-${d}/ic_launcher.png`), svg: svgs['kinlines-icon-dev.svg'], size: 48 * m });
  jobs.push({ out: join(androidRes('dev'), `mipmap-${d}/ic_launcher_foreground.png`), svg: svgs['kinlines-adaptive-foreground-dev.svg'], size: 108 * m });
}
const iosDir = join(app, 'ios/Runner/Assets.xcassets/AppIcon.appiconset');
const ios = [[20, [1, 2, 3]], [29, [1, 2, 3]], [40, [1, 2, 3]], [60, [2, 3]], [76, [1, 2]], [83.5, [2]], [1024, [1]]];
for (const [pt, scales] of ios) for (const s of scales) {
  jobs.push({ out: join(iosDir, `Icon-App-${pt}x${pt}@${s}x.png`), svg: svgs['kinlines-icon.svg'], size: Math.round(pt * s), opaque: true });
}
jobs.push({ out: join(here, 'kinlines-icon-1024.png'), svg: svgs['kinlines-icon-rounded.svg'], size: 1024 });
// Play: a square opaque 512 icon (Play rounds it) and the 1024 x 500 feature graphic.
jobs.push({ out: join(here, 'store/play-icon-512.png'), svg: svgs['kinlines-icon.svg'], size: 512, opaque: true });
jobs.push({ out: join(here, 'store/play-feature-graphic.png'), svg: featureGraphicSvg(), w: W, h: H, opaque: true });
for (const j of jobs) { j.w ??= j.size; j.h ??= j.size; }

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

const work = mkdtempSync(join(tmpdir(), 'kinlines-icons-'));
const page = `<!doctype html><meta charset="utf-8"><body><pre id="out"></pre><script>
const jobs = ${JSON.stringify(jobs.map((j) => ({ svg: j.svg, w: j.w, h: j.h })))};
(async () => {
  const res = [];
  for (const j of jobs) {
    const img = new Image();
    img.src = URL.createObjectURL(new Blob([j.svg], { type: 'image/svg+xml' }));
    await img.decode();
    const c = document.createElement('canvas'); c.width = j.w; c.height = j.h;
    const x = c.getContext('2d'); x.drawImage(img, 0, 0, j.w, j.h);
    const px = x.getImageData(0, 0, j.w, j.h).data;
    let bin = ''; for (let i = 0; i < px.length; i += 0x8000) bin += String.fromCharCode.apply(null, px.subarray(i, i + 0x8000));
    res.push(btoa(bin));
  }
  document.getElementById('out').textContent = 'BEGIN' + JSON.stringify(res) + 'END';
})();
</script>`;
const pagePath = join(work, 'render.html');
writeFileSync(pagePath, page);
const dom = execFileSync(findBrowser(), [
  '--headless=new', '--disable-gpu', '--no-first-run', '--no-default-browser-check',
  `--user-data-dir=${join(work, 'profile')}`, '--virtual-time-budget=60000', '--dump-dom', pathToFileURL(pagePath).href,
], { maxBuffer: 1 << 30, encoding: 'utf8' });
const m = dom.match(/<pre id="out">BEGIN(\[.*?\])END<\/pre>/s);
if (!m) throw new Error('Rendering failed: no output from the browser.');
const pixels = JSON.parse(m[1]);

// Minimal PNG encoder: 8-bit RGBA (colour type 6) or RGB (type 2), filter 0.
const crcTable = new Uint32Array(256).map((_, n) => { let c = n; for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1; return c >>> 0; });
const crc32 = (buf) => { let c = 0xffffffff; for (const b of buf) c = crcTable[(c ^ b) & 0xff] ^ (c >>> 8); return (c ^ 0xffffffff) >>> 0; };
function chunk(type, data) {
  const len = Buffer.alloc(4); len.writeUInt32BE(data.length);
  const td = Buffer.concat([Buffer.from(type, 'ascii'), data]);
  const crc = Buffer.alloc(4); crc.writeUInt32BE(crc32(td));
  return Buffer.concat([len, td, crc]);
}
function png(rgba, w, h, opaque) {
  const ch = opaque ? 3 : 4;
  const raw = Buffer.alloc(h * (w * ch + 1));
  for (let y = 0; y < h; y++) {
    const row = y * (w * ch + 1);
    raw[row] = 0;
    for (let x = 0; x < w; x++) for (let c = 0; c < ch; c++) raw[row + 1 + x * ch + c] = rgba[(y * w + x) * 4 + c];
  }
  const ihdr = Buffer.alloc(13);
  ihdr.writeUInt32BE(w, 0); ihdr.writeUInt32BE(h, 4);
  ihdr[8] = 8; ihdr[9] = opaque ? 2 : 6; ihdr[10] = 0; ihdr[11] = 0; ihdr[12] = 0;
  return Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk('IHDR', ihdr), chunk('IDAT', deflateSync(raw, { level: 9 })), chunk('IEND', Buffer.alloc(0))]);
}

jobs.forEach((j, n) => {
  mkdirSync(dirname(j.out), { recursive: true });
  writeFileSync(j.out, png(Buffer.from(pixels[n], 'base64'), j.w, j.h, !!j.opaque));
});
// Large store art is too big to pass back through the page as pixels, so Chrome screenshots it and the alpha channel
// is dropped here (the App Store refuses alpha).
const bigJobs = [
  // App Store: the universal creative asset (product page header + search results).
  { out: join(here, 'store/appstore-universal-5244x2950.png'), svg: appStoreUniversalSvg(), w: UW, h: UH },
];
function decodePng(buf) {
  let p = 8, w = 0, h = 0, type = 0; const idat = [];
  while (p < buf.length) {
    const len = buf.readUInt32BE(p), t = buf.toString('ascii', p + 4, p + 8), d = buf.subarray(p + 8, p + 8 + len);
    if (t === 'IHDR') { w = d.readUInt32BE(0); h = d.readUInt32BE(4); type = d[9]; if (d[8] !== 8 || d[12] !== 0) throw new Error('Unsupported PNG'); }
    if (t === 'IDAT') idat.push(d);
    p += 12 + len;
  }
  const bpp = type === 6 ? 4 : type === 2 ? 3 : 0;
  if (!bpp) throw new Error(`Unsupported PNG colour type ${type}`);
  const raw = inflateSync(Buffer.concat(idat)), stride = w * bpp, out = Buffer.alloc(w * h * 4), prev = Buffer.alloc(stride), cur = Buffer.alloc(stride);
  for (let y = 0; y < h; y++) {
    const f = raw[y * (stride + 1)], row = raw.subarray(y * (stride + 1) + 1, (y + 1) * (stride + 1));
    for (let i = 0; i < stride; i++) {
      const a = i >= bpp ? cur[i - bpp] : 0, b = prev[i], c = i >= bpp ? prev[i - bpp] : 0;
      let v = row[i];
      if (f === 1) v += a; else if (f === 2) v += b; else if (f === 3) v += (a + b) >> 1;
      else if (f === 4) { const q = a + b - c, pa = Math.abs(q - a), pb = Math.abs(q - b), pc = Math.abs(q - c); v += pa <= pb && pa <= pc ? a : pb <= pc ? b : c; }
      cur[i] = v & 255;
    }
    for (let x = 0; x < w; x++) for (let c = 0; c < 4; c++) out[(y * w + x) * 4 + c] = c < bpp ? cur[x * bpp + c] : 255;
    cur.copy(prev);
  }
  return { w, h, rgba: out };
}
for (const j of bigJobs) {
  writeFileSync(join(work, 'big.svg'), j.svg);
  writeFileSync(join(work, 'big.html'), `<!doctype html><style>html,body{margin:0;overflow:hidden}</style><img src="big.svg" width="${j.w}" height="${j.h}">`);
  const shot = join(work, 'big.png');
  execFileSync(findBrowser(), [
    '--headless=new', '--disable-gpu', '--no-first-run', '--no-default-browser-check', '--hide-scrollbars',
    `--user-data-dir=${join(work, 'profile')}`, '--force-device-scale-factor=1', `--window-size=${j.w},${j.h}`,
    '--virtual-time-budget=20000', `--screenshot=${shot}`, pathToFileURL(join(work, 'big.html')).href,
  ], { stdio: 'ignore' });
  const img = decodePng(readFileSync(shot));
  if (img.w !== j.w || img.h !== j.h) throw new Error(`Screenshot is ${img.w} x ${img.h}, expected ${j.w} x ${j.h}`);
  mkdirSync(dirname(j.out), { recursive: true });
  writeFileSync(j.out, png(img.rgba, j.w, j.h, true));
}

console.log(`PNGs: ${jobs.length + bigJobs.length} written (Android main + dev, iOS AppIcon, shared/brand/kinlines-icon-1024.png, shared/brand/store)`);
