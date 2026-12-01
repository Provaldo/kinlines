# ISSUE-012 - Search didn't find "'Αλέξανδρος" by typing "αλεξανδρος"

- **Date:** 2026-12-01
- **Area:** domain / search / database
- **Status:** Resolved

## Symptom
On the phone, a contact imported as "'Αλέξανδρος" (a stray apostrophe from the phone's contacts) wasn't found by
"αλεξανδρος". Real contacts carry symbols: apostrophes, dots, dashes, emoji.

## Root cause
Search matches the start of a name word (BR-PERSON-04) and words were split on spaces only, so the first word was
"'αλεξανδροσ" and didn't start with "αλεξανδροσ".

## Fix
`normalizeSearch()` turns anything that isn't a letter, digit or mark into a word break, for the stored `search_key`,
the query, and the import list. Schema v13 (no table change) recomputes `search_key` for existing people. "Anne-Marie"
is now also found by "marie". A query of only symbols matches everyone, like an empty one.

## Prevention
Test search with names as phones store them (symbols, emoji, two scripts), not only clean sample names.
