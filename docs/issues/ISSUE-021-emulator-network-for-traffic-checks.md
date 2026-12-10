# ISSUE-021 — Emulator network checks: DNS drops out and `-tcpdump` misses app traffic

- **Date:** 2026-12-10
- **Area:** tooling / android emulator
- **Status:** Resolved (workaround)

## Symptom
During the T15 spike (usage API threat model) on the Pixel 8 emulator (Android 17):
1. With 2 GB of RAM the low-memory killer closed the app right after launch ("min watermark is breached and swap
   is low").
2. A few minutes after boot every name lookup failed (`ping: unknown host`, "Failed host lookup") while
   `ping 8.8.8.8` worked. ML Kit's upload then failed for that reason, which looked like "blocked" but wasn't.
3. `emulator -tcpdump file.pcap` captured some system traffic but none of the app's (not even a request that
   succeeded), so the capture can't show what an app sent.

## Root cause
1. The AVD's default memory is too small for a release build with the camera and Google Play services.
2. Most likely Cloudflare WARP on the host: it takes over DNS, and the emulator's forwarded DNS stops answering.
3. On recent system images the Wi-Fi path the app uses doesn't go through the interface `-tcpdump` records.

## Fix
Start the emulator with `-memory 4096 -dns-server 8.8.8.8,1.1.1.1 -no-snapshot-load`. For evidence of what a
library sends, use its own log with a control build that proves the log lines appear (the T15 V0 build), or a
per-app traffic monitor on a real phone.

## Prevention
Before reading "it couldn't send" as "it was blocked", check that the device can resolve names and that a control
build really does send.
