# ADR-0015 — Local notifications for reminders

- **Status:** Accepted
- **Date:** 2026-11-23
- **Deciders:** Owner
- **Scope:** Product + Flutter

## Context
M4 adds reminders for follow-ups and important dates (F-006, F-007). They must work offline, with no server (ADR-0003),
on Android and iOS, and respect privacy: nothing sensitive on the lock screen (BR-REM-03). Android 13+ needs the
runtime `POST_NOTIFICATIONS` permission; exact alarms (`SCHEDULE_EXACT_ALARM`) are restricted and need a special
permission users must grant in system settings.

## Options considered
1. **`flutter_local_notifications` + `timezone` + `flutter_timezone`**: the de-facto Flutter package (Android, iOS,
   desktop), schedules zoned notifications on the device, no server. Actively maintained.
2. **Push notifications (FCM / APNs)**: needs a server and accounts, sends data off the device. Contradicts ADR-0003.
3. **Background jobs (`workmanager`) that post notifications**: imprecise and battery-limited on iOS, and more moving parts.

## Decision
Option 1, with these rules:
- **Scheduling:** `zonedSchedule` with `AndroidScheduleMode.inexactAllowWhileIdle`: no exact-alarm permission; a few
  minutes of delay is fine for "today at 09:00" reminders. Time zones from `flutter_timezone` + bundled `timezone`
  data (no network; verified in the implementation PR that `http` is never called at runtime).
- **Reconcile, don't track:** a `ReminderScheduler` computes the full set of reminders for the next **60 days** from
  the database (pure domain function, unit-tested) and re-syncs on app start, after any change to dates / follow-ups /
  settings, and at midnight. iOS allows at most 64 pending notifications, so the nearest 60 are scheduled.
- **Permission:** asked in context, the first time the user saves something with a reminder; never on first launch.
  If denied, the app works normally and Settings shows "Notifications are off" with a link to system settings.
- **Privacy:** notifications show only the person's display name and the event type ("Maria's birthday today",
  "Follow up with Nikos"); never fact contents, notes or follow-up topics. Android `visibility: private` with a public
  version "Circles · 1 reminder"; iOS hides previews when locked per the user's system setting.
- **Tapping** a notification opens the person's page (payload = person id only).
- **Settings storage:** a small `app_settings` key-value table in the encrypted database (reminder time, reminders
  on/off). No new storage package.

## Consequences
- Positive: reminders work fully offline; no server, accounts or data leaving the phone; one tested place decides
  what is scheduled.
- Negative: inexact timing (minutes); Android OEM battery savers can delay or drop notifications (documented in QA);
  more platform setup (Android manifest receivers, iOS AppDelegate) that only a device run verifies.
- Follow-ups: add the three packages to tech-stack.md; `NotificationService` interface in `core/notifications`
  (ARCHITECTURE: platform code behind an interface, faked in tests); QA on a real Android phone and via TestFlight.

## Update 2026-12-01
On a Samsung A55, `visibility: private` still showed the text on the lock screen (the phone's default is "show
content"), and the plugin has no public version. Owner decision: notification texts carry no names at all, only the
event type and when (BR-REM-03, ISSUE-013).
