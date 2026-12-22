# Kinlines brand mark

**The idea:** many lives rise from scattered roots, braid into one trunk where they meet (the lit knots: shared
moments), and open into a crown of dotted branches: futures that haven't happened yet. Chosen by the owner on
2026-12-13 (direction H, "Many threads", after A–G on the design canvas). Inspired by the structure of a world
tree; deliberately not its look (our colours, lit meeting points, dotted futures).

| Element | Value |
|---|---|
| Strands | 18, six per colour, alternating |
| Colours (dark) | purple `#9B5CFF`, blue `#2E7BFF`, red `#FF3355` on `#0E0F18`, indigo mist `#6F6BFF` |
| Colours (light) | `#7417E6`, `#0A4FE0`, `#E0102F` |
| Knot lights | indigo `#6F6BFF`, pink `#FF44AA`, violet `#C34DFF`, white core |
| Line weight | 4 (in 512 units) |

## Files
All generated; edit `generate.mjs`, never the outputs.

- `kinlines-icon.svg`: square, opaque (iOS, stores).
- `kinlines-icon-rounded.svg`, `kinlines-icon-1024.png`: rounded tile (website, docs, legacy Android).
- `kinlines-icon-dev.svg`, `kinlines-adaptive-foreground-dev.svg`: the dev build's icon, with a DEV label.
- `kinlines-adaptive-foreground.svg`, `kinlines-adaptive-monochrome.svg`: Android 8+ adaptive layers (108 dp; the
  tile drawn over the middle 76 dp) and the Android 13 themed-icon layer.
- `kinlines-mark-light.svg`: the mark alone for light backgrounds.
- `store/play-icon-512.png` (square, opaque; Play rounds it) and `store/play-feature-graphic.png` (1024 × 500: the
  mark, "Kinlines" and the tagline in Manrope, the app's font): Play listing graphics (store-listing.md).
- `store/appstore-universal-5244x2950.png`: the App Store header and search result art (one universal 16:9 asset;
  the mark, name and tagline inside Apple's safe area, faint threads and glows around it). Large, so Chrome screenshots it.
- `store/frame.mjs` + `store/captions.json`: the App Store images (`store/screenshots/ios/<lang>/framed/`), each
  simulator capture in a phone frame under a headline; run `node shared/brand/store/frame.mjs` (store-listing.md).

## Regenerating
```
node shared/brand/generate.mjs            # SVGs + every PNG
node shared/brand/generate.mjs --svg-only
```
It writes:
- Android `apps/flutter/android/app/src/main/res/mipmap-*/ic_launcher*.png` (legacy, foreground, monochrome);
- the dev flavor's `src/dev/res/mipmap-*` (DEV label);
- iOS `AppIcon.appiconset` (opaque RGB; the App Store refuses alpha);
- `kinlines-icon-1024.png`.

PNGs are rendered by headless Chrome or Edge (set `CHROME` to its path if it isn't found) and encoded by the script,
so nothing needs installing. `mipmap-anydpi-v26/ic_launcher.xml` and `values/ic_launcher_background.xml` are written
by hand and point at these files.
