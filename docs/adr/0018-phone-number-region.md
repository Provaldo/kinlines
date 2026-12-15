# ADR-0018 — The country used for phone numbers

- **Status:** Accepted
- **Date:** 2026-11-24
- **Deciders:** Owner
- **Scope:** Product + Flutter

## Context
BR-CONTACT-04 turns numbers without a country code (`69…`) into international format using "the phone's region",
for comparisons (F-010 import and Update from phone) and for links (F-011: WhatsApp, Viber, Signal need `+30…`).
F-010 first took the region from the device locale. The F-010 emulator check showed the problem: a phone set to
English (US) with a Greek SIM has region `US`, so `6912345678` became `+16912345678`, was kept next to
`+306912345678`, and links built from it would open the wrong number.

## Options considered
1. **Settings picker only:** "Country for phone numbers", defaulting to the locale's region.
2. **SIM country only (Android):** read `TelephonyManager` through a platform channel; iOS has no reliable API
   (`CTCarrier` is deprecated and returns placeholder values), so it falls back to the locale.
3. **Both:** the SIM country as the automatic value on Android, the locale elsewhere, and a Settings picker that
   overrides it.
4. **Keep the locale** and ask users to set their region.

## Decision
Option 3 (owner, 2026-11-24). The region is, in order:
1. the country picked in **Settings → Country for phone numbers** (stored in `app_settings` as `phone_region`;
   absent = Automatic);
2. Automatic on Android: the SIM's country (`simCountryIso`), else the network's (`networkCountryIso`);
3. the device locale's country;
4. none: numbers without a country code are compared by digits and not turned into links.

Platform code: a `MethodChannel` (`app.kinlines/device`, method `simCountry`) in `MainActivity.kt`, a few lines of
Kotlin. It needs **no permission** (`READ_PHONE_STATE` is not required for the ISO codes) and returns only a
two-letter country code, never a number or carrier name. iOS registers no handler; Dart treats the missing
handler as "unknown". Behind `deviceRegionProvider` (`core/platform`), overridden in tests. No package is added.

The picker lists the countries the app can normalize (`phone_regions.dart`); a country missing there can't be picked
until it's added to that table.

## Consequences
- BR-CONTACT-04 says where the region comes from; Settings gets one row.
- Changing the country changes how existing numbers without a code are compared and linked; stored values never
  change (they are kept as entered).
- New native code is limited to this one channel; anything bigger needs its own ADR.
