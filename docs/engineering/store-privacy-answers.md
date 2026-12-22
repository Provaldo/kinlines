# Store privacy answers (M9)

What to pick in **Google Play → App content → Data safety** and **App Store Connect → App Privacy**. It must match the
[privacy policy](https://provaldo.github.io/kinlines/privacy/) (`site/privacy/`) and what the app really sends
([usage-report-format](usage-report-format.md), [crash-report-format](crash-report-format.md)). Any change to what is
sent updates this page, the policy and both store forms in the same release.

## What leaves the phone, in store terms
"Collected" in both stores means *sent off the device*. Kinlines sends only two things, only when the user taps Send
after seeing the exact data, to our own server (Cloudflare is our service provider, not a third party we share with):

| Sent | In the usage report | In the problem report | Store category |
|---|---|---|---|
| Feature counts per week, days opened, settings changed (counts), sizes (numbers of people, circles, open reconnects) | ✔ | | App activity → App interactions |
| Feedback ratings + optional comment | ✔ | | App activity → Other user-generated content |
| Optional comment | | ✔ | App activity → Other user-generated content |
| Error type, code locations, counts, days | | ✔ | App info and performance → Crash logs |
| App version, Android / iOS version | ✔ (app, platform) | ✔ | App info and performance → Diagnostics |
| Random report id (per install) + the install key's public half | ✔ | ✔ | Device or other IDs |
| App language | ✔ | | (part of App interactions; not a separate type) |
| Chosen appearance (system / light / dark) and colour theme (F-026) | ✔ | | (part of App interactions; not a separate type) |

**Not collected** (stays on the phone, never sent): contacts, people, notes, dates, photos/camera, location, messages,
the user's own cards, backups and exports (the user saves or shares them; Kinlines doesn't send them). The IP address
is seen by Cloudflare to deliver the request and rate-limit it, but not stored and not used for anything else, so it
isn't declared (no location is derived from it).

## Google Play: Data safety
**Data collection and security**
- Does your app collect or share any of the required user data types? **Yes**
- Is all of the user data collected by your app encrypted in transit? **Yes** (the app connects only to one fixed `https://` address, TLS through Cloudflare; redirects are not followed)
- Which of the following methods of account creation does your app support? **My app does not allow users to create an
  account** (wording may differ; pick "no accounts").
- Data deletion: users can ask for their data to be deleted by email with the report id (policy, "Your choices and
  rights"). If asked for a URL: `https://provaldo.github.io/kinlines/privacy/`.

**Data types** — tick exactly these:

| Category → type | Collected | Shared | Processed ephemerally | Required or optional | Purposes |
|---|---|---|---|---|---|
| App activity → App interactions | Yes | No | No | **Optional** | Analytics |
| App activity → Other user-generated content | Yes | No | No | **Optional** | Analytics, App functionality (feedback and fixing problems) |
| App info and performance → Crash logs | Yes | No | No | **Optional** | App functionality (fixing problems), Analytics |
| App info and performance → Diagnostics | Yes | No | No | **Optional** | App functionality, Analytics |
| Device or other IDs | Yes | No | No | **Optional** | Analytics (telling reports from the same install apart; deletion by id) |

Everything else: not collected. "Shared" is **No** for all: Cloudflare processes the data on our behalf (service
provider), which Google doesn't count as sharing. No ads, no advertising ID.

The resulting store page should read: *No data shared with third parties · Data collected (optional): App activity, App
info and performance, Device or other IDs · Data is encrypted in transit · You can request that data be deleted.*

## Apple: App Privacy
- Do you or your third-party partners collect data from this app? **Yes**
- **Tracking:** none of the data is used for tracking (no ads, no data brokers, nothing combined with other companies'
  data).
- **Linked to the user:** **No** for every type. There is no account, name, email or device id; the report id is a
  random number made by the app, unrelated to the person or the phone's identifiers.

| Apple data type | Purposes | Linked to user | Tracking |
|---|---|---|---|
| Usage Data → Product Interaction | Analytics | No | No |
| Diagnostics → Crash Data | App Functionality, Analytics | No | No |
| Diagnostics → Other Diagnostic Data (app and OS version) | App Functionality, Analytics | No | No |
| User Content → Other User Content (the optional comment and feedback) | Analytics, App Functionality | No | No |
| Identifiers → Device ID (the per-install report id) | Analytics | No | No |

Apple's "optional disclosure" exemption (infrequent, user-initiated feedback) does **not** apply: one of its conditions
is that the user's name or account appears on the submission, which Kinlines never has. So all five are declared.

The resulting label: *Data Not Linked to You: Usage Data, Diagnostics, User Content, Identifiers.* No "Data Used to
Track You", no "Data Linked to You".

## Why these answers are on the cautious side
- The per-install report id is declared as an identifier even though it's random and app-only: both stores count
  app-scoped install ids as "Device or other IDs" / "Device ID".
- The comment is declared as user content because the user can type anything into it.
- Over-declaring an optional, unshared type costs little; under-declaring is what gets apps pulled.

Sources checked 2026-12-17: Google Play Console Help, "Provide information for Google Play's Data safety section";
Apple, "App privacy details on the App Store". Check the forms' current wording when filling them in.
