# ADR-0019 — Exchanging contact cards (QR, share sheet, incoming files)

- **Status:** Accepted (owner, 2026-11-24; the scanner choice is confirmed by the spike below)
- **Date:** 2026-11-24
- **Deciders:** Owner
- **Scope:** Product + Flutter

## Context
F-015 shares "My card" and people's contact details, and receives cards from others, with no server and no
account (ADR-0003, vision non-goals). Owner direction 2026-11-24: QR and share sheet now, **NFC deferred**. Four
technical needs: a card format, drawing QR codes, scanning them, and sending / receiving files through other apps.

## Options considered
**Format**
1. **vCard 3.0** (RFC 2426): read by every phone's camera and contacts app, so a card works even for someone without
   Circles. `flutter_contacts` (ADR-0016, already in use) has a pure-Dart vCard reader / writer
   (`FlutterContacts.vCard.export / import`: no permission, no platform call).
2. A Circles-only format (JSON in the QR): only Circles can read it. Rejected.

**Drawing QR codes**
1. **`qr`** (pure Dart encoder, maintained, one dependency) + a small `QrCode` painter in the design system.
2. `qr_flutter`: popular, but last released in 2023. Rejected for a new dependency.
3. `pretty_qr_code`: styling we don't need; pins an older `qr`.

**Scanning**
1. **`mobile_scanner`** (maintained): Android uses Google ML Kit **bundled** in the app (default; +3–10 MB, no
   model download), iOS uses Apple's Vision framework. Needs the camera permission.
2. No in-app scanner: the phone's camera reads the QR and offers "Add contact" to the **phone's** contacts; the
   user then imports into Circles (F-010). No camera code, but "Met at" and the follow-up are lost, and it's 3+
   steps.

**Sharing and receiving files**
1. **`share_plus`** (Flutter Community, maintained) for the share sheet (`.vcf` + text).
2. Receiving `.vcf`: **Android** intent filters (`VIEW` / `SEND` for `text/x-vcard`, `text/vcard`) and **iOS**
   document types; delivered to Dart either with **`receive_sharing_intent`** or with a small own channel in
   `MainActivity.kt` / `AppDelegate.swift` (like ADR-0018).

## Decision
- Format: vCard 3.0 through `flutter_contacts`' vCard API, behind a pure `CardCodec` (tested round trip).
- QR: `qr` + own `QrCode` painter (always dark on light, quiet zone, error correction M).
- Scanning: `mobile_scanner`, **after a spike** that checks on a device that the bundled ML Kit makes no network
  calls of its own (Google documents that ML Kit may send usage metrics). If it does and can't be turned off: option 2
  (system camera) for v1, and an ADR update.
- Share sheet: `share_plus`.
- Receiving: own intent filters; `receive_sharing_intent` vs own channel decided in the same spike (smaller native
  code wins).
- All behind interfaces in `core/platform` (`Scanner`, `Sharer`, `IncomingFiles`), faked in tests.
- Each package's source is checked for network code before it's added to `tech-stack.md`.

## Spike result (2026-11-24)
Scratch app with `mobile_scanner` 7.5.0 (bundled ML Kit) and `qr` 4.0.1, release build, Pixel 8 emulator
(Android 17):
- **ML Kit brings a telemetry uploader.** The merged manifest gains `INTERNET` and `ACCESS_NETWORK_STATE` from
  `com.google.android.datatransport:transport-backend-cct` (Google's usage-log transport), plus its job service.
  The Circles release build today has **no `INTERNET` permission at all** (checked: merged `prodRelease` manifest),
  which is a privacy property worth keeping.
- **With both permissions removed** (`tools:node="remove"` in our manifest), the scanner still works fully offline:
  a vCard QR (version 10, 165 bytes, Greek name) decoded in 269 ms as a contact (`contactInfo`, name and number
  correct). ML Kit **does** try to send usage events: the log shows "Error scheduling event … ACCESS_NETWORK_STATE"
  repeatedly, harmlessly, with no crash.
- **Receiving files:** `receive_sharing_intent` needs an iOS Share Extension target for the share sheet; plain
  "Open with" needs only intent filters (Android) and document types + `application(_:open:)` (iOS). A small own
  channel (`app.kinlines/incoming`, like ADR-0018's) is less native code than the package.

**So, decided:**
- `mobile_scanner` with the bundled model, and the app manifest **removes `INTERNET` and `ACCESS_NETWORK_STATE`**
  (`tools:node="remove"`). The release app therefore can't reach the network at all; ML Kit's usage events fail on
  the device. A project rule (`tool/check_rules.dart`) keeps both removals in the manifest.
- Receiving `.vcf`: intent filters / document types + own `app.kinlines/incoming` channel; no
  `receive_sharing_intent`.
- iOS: Apple's Vision framework is on-device; App Store privacy details still list no data collection.

## Consequences
- Camera permission (Android `CAMERA`, iOS `NSCameraUsageDescription`), asked in context only.
- App size grows by the bundled ML Kit model on Android.
- Privacy policy (M9): cards are exchanged device to device; Circles uploads nothing.
- NFC stays out until an ADR revisits it.

## Amendment (2026-12-10): ADR-0024
The release app may now hold `INTERNET` for the usage report (ADR-0024). `ACCESS_NETWORK_STATE` and ML Kit's
telemetry backend (`TransportBackendDiscovery`) stay removed; the T15 spike showed each one blocks the telemetry
on its own. `tool/check_rules.dart` checks those two instead of `INTERNET`.
