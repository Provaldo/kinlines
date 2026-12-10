// The comment is the only free text in a report (threat model T19, T21).
// Clean what is exact; flag what only looks suspicious; never reject for content.

/** Control characters except line feed (tab and CR included). */
const controls = /[\u0000-\u0009\u000B-\u001F\u007F-\u009F]/gu;
/** Bidi embedding / override / isolate controls, used to hide or reorder text. */
const bidi = /[‪-‮⁦-⁩]/gu;
/** Zero-width spaces and word joiners. The zero-width (non-)joiner stays: emoji and some scripts need it. */
const zeroWidth = /[​⁠﻿]/gu;

/** NFC, line breaks as `\n`, hidden characters removed, trimmed. */
export function cleanComment(text: string): string {
  return text
    .normalize('NFC')
    .replace(/\r\n?/gu, '\n')
    .replace(controls, '')
    .replace(bidi, '')
    .replace(zeroWidth, '')
    .trim();
}

export type CommentFlag = 'markup' | 'formula' | 'script' | 'prompt';

const patterns: Record<CommentFlag, RegExp[]> = {
  markup: [/<\s*\/?\s*[a-z!][a-z0-9-]*(\s[^>]*)?>/iu, /\bon[a-z]+\s*=\s*["']/iu],
  // A function call or cell reference at the start of a line; a lone "=)" is not one.
  formula: [
    /^\s*[=+\-@]\s*[a-z_][a-z0-9_.]*\s*\(/imu,
    /^\s*=\s*\$?[a-z]{1,3}\$?\d+/imu,
    /\b(hyperlink|importxml|importdata|importrange|webservice)\s*\(/iu,
  ],
  script: [
    /<\s*script/iu,
    /javascript\s*:/iu,
    /\beval\s*\(/iu,
    /\b(document|window)\s*\.\s*[a-z]/iu,
    /\b(drop\s+table|union\s+(all\s+)?select|insert\s+into|delete\s+from)\b/iu,
    /;\s*--/u,
  ],
  prompt: [
    /\b(ignore|disregard|forget|override)\b.{0,40}\b(previous|prior|above|earlier|all|your)\b.{0,40}\b(instructions?|prompts?|rules?|messages?|guidelines?)\b/isu,
    /\b(system prompt|you are now|act as an?|jailbreak|developer mode|do anything now)\b/iu,
    /^\s*(system|assistant|developer)\s*:/imu,
    /\[\s*\/?\s*(system|inst|assistant)\s*\]|<\|[a-z_]+\|>/iu,
    /(αγνόησε|αγνοήστε|ξέχνα).{0,40}(οδηγ|κανόν|εντολ)/isu,
  ],
};

/** Which suspicious shapes the (cleaned) comment has. Heuristic: for marking, never for refusing. */
export function commentFlags(text: string): CommentFlag[] {
  return (Object.keys(patterns) as CommentFlag[]).filter((flag) =>
    patterns[flag].some((re) => re.test(text)),
  );
}
