# Reference app (visual direction)

- **Status:** ✅ Analyzed 2026-11-23
- **App:** "Masked Kink: Meet, Chat & Date" by Masked Connections, Android only
  ([Play Store](https://play.google.com/store/apps/details?id=com.maskedkink)).
- **Source material:** 7 store screenshots, kept locally in `docs/design/reference/`. They are git-ignored because they are
  third-party, copyrighted images with people's photos, and the repo may become public.

We take **mood, palette direction and layout patterns**. We do **not** copy branding, logo, illustrations, fonts
with a brand character (the script CTA font), copy or assets.

## Analysis

### Color palette & mood
- **Dark-first, night-time, intimate.** Surfaces are near-black with a blue/violet tint, never pure black. Three steps:
  page background (darkest), cards a step lighter, elevated items (input bar, bottom nav) lighter again.
- **Brand: violet / indigo.** Solid periwinkle-violet app bars, lavender for "highlighted" chat bubbles, and a
  **magenta → indigo gradient** on the main call-to-action buttons.
- **Semantic accents are bright and saturated** against the dark background: mint green = yes/accept/online,
  coral-pink = no/reject, orange = a second category color, gold = a selection/picker accent, pink = like/heart.
- **Category color coding:** each section has its own color. The section label is a pill in that color, and the
  selected card gets a 2 px outline in the same color. This fits Kinlines well (see mapping below).
- Store-listing background: deep navy → purple vertical gradient (marketing only, not in-app).

### Typography
- Geometric sans throughout (Poppins / Montserrat-like): bold for names and titles, regular for body, small caps-like
  uppercase with tracking for pill labels ("PRIVACY", "PLAY STYLE").
- A script font on the CTA buttons ("Continue", "Start", "Dare"). That's brand character, so we **don't** adopt it.
- Secondary text is mid-grey on dark cards (needs contrast checking, see a11y).

### Shape language
- Large radii: cards ≈ 16 dp, buttons and pills fully rounded (stadium), and the phone frame and sheets ≈ 24 dp.
- Flat surfaces, separated by tone rather than shadows. Outlines are used for the "selected" state.
- Circular avatars with a **status dot** (green/yellow) and a small badge overlay at the bottom-right.
- Round icon buttons in a row (undo / no / like / yes / boost), with the primary ones larger and filled.

### Navigation pattern
- Bottom navigation with 5 outline icons, the active one filled white, **no labels**. (We'll keep labels, because
  icon-only navigation hurts accessibility and discoverability.)
- A colored top app bar with title and actions. A segmented pill toggle ("All users / Popular") for sub-views.
- A floating, full-width gradient CTA pinned above the bottom edge.
- Bottom sheets with wheel pickers (self-destruct timer).

### Motion & micro-interactions
Not visible in screenshots. Assume: subtle, quick (150–250 ms), respects reduce-motion (ADR-0013).

## What we adopt → where it goes in Kinlines
| Reference pattern | Kinlines use |
|---|---|
| Dark, violet-tinted surfaces, three tone steps | Dark theme surfaces. Light theme derived with the same hue family. |
| Violet/indigo brand + magenta→indigo gradient CTA | Brand color; gradient only on the one primary action per screen ("Reach out", "Log interaction"). |
| Category color + pill label + outlined selected card | **Circle colors**: Family, Friends, Flirts, Business each get an accent; circle chips and pickers use pill + outline. |
| Avatar with status dot + badge | `PersonAvatar`: initials or photo, with a **contact-status** dot (on track / due / overdue) shown as **dot + icon**, never color alone. |
| Round action-button row | Quick actions on the person profile: call, SMS, WhatsApp, email, log (M6). |
| Chat-bubble thread with timestamps | **Interaction timeline** (M3): bubbles per interaction, date separators as pills. |
| Selectable option cards (icon + title + description) | Medium picker, circle picker, goal frequency picker. |
| Segmented pill toggle | List filters (e.g. "All / Due"). |
| Bottom sheet + wheel picker | Reminder time / follow-up date pickers. |

## What we deliberately don't adopt
- The mask logo, name, script font, illustrations, wave header art, copy.
- Photo-first swipe cards and match mechanics. Contacts rarely have big photos, so we use initials avatars and info-first rows.
- Icon-only bottom navigation (we use labels).
- Monetization UI (coins, boost, premium).
- Mid-grey-on-dark-grey small text where it fails 4.5:1 contrast.

## Decisions (owner, 2026-11-23)
- **Theme default:** follow the system setting. **Dark is designed first** (matches the reference), and light is derived from it.
- **Brand hue:** same mood as the reference, but **lighter and closer to blue**, a blue-violet / periwinkle that suggests
  connection, ease and friendliness (blue already reads as "friends/social"). The CTA gradient follows: violet → blue
  instead of magenta → indigo. Exact values are set in `tokens.json` and contrast-checked (ADR-0013).
- **Font:** **Manrope** (OFL, variable weight 200–800, covers Latin + **Greek** + Cyrillic). It is bundled as an asset,
  never fetched at runtime (no network calls, CLAUDE.md rule 9).

Results feed into `shared/design-tokens/tokens.json` and `components.md`.
