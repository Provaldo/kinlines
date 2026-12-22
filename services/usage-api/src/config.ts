// Limits from usage-report-format.md and the threat model (T5, T12, Q4).

/** Largest accepted request body, in bytes (T5). */
export const maxBodyBytes = 16 * 1024;

/** Longest comment after cleaning, in characters (code points). */
export const maxCommentChars = 2000;

/** Highest count accepted for one key in one week, or one setting overall. */
export const maxCount = 10_000;

/** Highest accepted size (people, circles, open reconnects). */
export const maxSize = 100_000;

/** Most keys in one week's `counts` or in `settings`. */
export const maxKeys = 64;

/** New rows accepted per UTC day across all installs (T12, T13). */
export const dailyInsertCap = 1000;

/** No report says counting started before this day (F-017 shipped in Dec 2026). */
export const earliestSince = '2026-01-01';

/** Feedback parts and ratings (format 1). */
export const feedbackParts = [
  'reachOut',
  'people',
  'person',
  'upcoming',
  'weeklyPlan',
  'giftIdeas',
  'contactGoals',
  'myCard',
] as const;
export const feedbackRatings = ['useful', 'notSure', 'notUseful', 'notTried'] as const;

/** Format 2 (F-026): the light / dark choice in `prefs.appearance`. */
export const appearances = ['system', 'light', 'dark'] as const;

/** The joke for hand-made invalid requests; the app never sends one (T19). */
export const invalidMessage = "Please don't do that. You know what you did. :)";

/** Most problems in one crash report (BR-CRASH-02: the phone keeps at most 20). */
export const maxCrashProblems = 20;

/** Most frames per problem (crash-report-format.md). */
export const maxCrashFrames = 30;

/** Crash reports accepted per install per UTC day (T22): a phone has no reason to send more. */
export const crashesPerInstallPerDay = 5;
