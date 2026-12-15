import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:kinlines/core/utils/text_normalize.dart';
import 'package:kinlines/features/people/domain/person.dart';

part 'person_rules.freezed.dart';

/// Longest first / last name or nickname.
const maxNameLength = 80;

/// Longest notes text.
const maxNotesLength = 10000;

/// Longest "Met at" (BR-CARD-04).
const maxMetWhereLength = 100;

enum PersonField { firstName, lastName, displayName, notes, circle, metWhere }

enum PersonError { required, tooLong }

@freezed
sealed class PersonValidation with _$PersonValidation {
  /// [draft] is cleaned: trimmed, empty optionals as null.
  const factory valid(PersonDraft draft) = PersonValid;

  const factory invalid(Map<PersonField, PersonError> errors) = PersonInvalid;
}

/// BR-PERSON-01: first name and circle required; everything trimmed; empty
/// optional fields stored as null; duplicates allowed.
PersonValidation validatePerson(PersonDraft input) {
  String? clean(String? s) {
    final t = s?.trim();
    return (t == null || t.isEmpty) ? null : t;
  }

  final draft = PersonDraft(
    firstName: input.firstName.trim(),
    lastName: clean(input.lastName),
    displayName: clean(input.displayName),
    notes: clean(input.notes),
    circleId: input.circleId,
    metWhere: clean(input.metWhere),
    metOn: input.metOn,
  );

  final errors = <PersonField, PersonError>{
    if (draft.firstName.isEmpty) PersonField.firstName: PersonError.required,
    if (draft.circleId.isEmpty) PersonField.circle: PersonError.required,
    if (draft.firstName.length > maxNameLength)
      PersonField.firstName: PersonError.tooLong,
    if ((draft.lastName?.length ?? 0) > maxNameLength)
      PersonField.lastName: PersonError.tooLong,
    if ((draft.displayName?.length ?? 0) > maxNameLength)
      PersonField.displayName: PersonError.tooLong,
    if ((draft.notes?.length ?? 0) > maxNotesLength)
      PersonField.notes: PersonError.tooLong,
    if ((draft.metWhere?.length ?? 0) > maxMetWhereLength)
      PersonField.metWhere: PersonError.tooLong,
  };
  return errors.isEmpty
      ? PersonValidation.valid(draft)
      : PersonValidation.invalid(errors);
}

/// BR-PERSON-02: nickname if set, otherwise "first last" (or first only).
String displayLabel(Person p) =>
    p.displayName ?? [p.firstName, ?p.lastName].join(' ');

/// BR-PERSON-04: normalized words of first name, last name and nickname,
/// stored as `search_key`.
String searchKeyOf(Person p) =>
    searchKeyFor(p.firstName, p.lastName, p.displayName);

/// [searchKeyOf] from the raw name parts (also used by the v13 migration).
String searchKeyFor(String first, String? last, String? nickname) =>
    normalizeSearch([first, ?last, ?nickname].join(' '));

/// BR-PERSON-04: every query word must match the start of a name word,
/// ignoring case and accents. An empty query matches everyone.
bool matchesSearch(Person p, String query) {
  final words = normalizeSearch(query).split(' ').where((w) => w.isNotEmpty);
  if (words.isEmpty) return true;
  final nameWords = searchKeyOf(p).split(' ');
  return words.every((q) => nameWords.any((w) => w.startsWith(q)));
}

/// BR-PERSON-03 + BR-PERSON-07: favorites first; then by normalized display
/// label (Latin before Greek by code point), last name, creation time.
List<Person> sortPeople(Iterable<Person> people) =>
    [...people]..sort(comparePeople);

int comparePeople(Person a, Person b) {
  if (a.isFavorite != b.isFavorite) return a.isFavorite ? -1 : 1;
  final byLabel = normalizeText(displayLabel(a))
      .compareTo(normalizeText(displayLabel(b)));
  if (byLabel != 0) return byLabel;
  final byLast = normalizeText(a.lastName ?? '')
      .compareTo(normalizeText(b.lastName ?? ''));
  if (byLast != 0) return byLast;
  return a.createdAt.compareTo(b.createdAt);
}

/// BR-PERSON-08: how many people each People filter shows, ignoring search.
/// Archived people count only under Archived (BR-PERSON-05). A filter that
/// is missing from the map has 0 people.
Map<PeopleFilter, int> countPeopleByFilter(Iterable<Person> people) {
  final counts = <PeopleFilter, int>{};
  void add(PeopleFilter f) => counts[f] = (counts[f] ?? 0) + 1;
  for (final p in people) {
    if (p.isArchived) {
      add(const PeopleFilter.archived());
      continue;
    }
    add(const PeopleFilter.all());
    if (p.isFavorite) add(const PeopleFilter.favorites());
    add(PeopleFilter.circle(p.circleId));
  }
  return counts;
}

/// BR-PERSON-09: a person's letter on the A–Z bar: the first character of
/// the normalized display label (accents removed), uppercase; `#` when it
/// isn't a letter (a digit or symbol).
String indexLetter(Person p) {
  final label = normalizeText(displayLabel(p));
  if (label.isEmpty) return '#';
  final first = String.fromCharCode(label.runes.first);
  return _letter.hasMatch(first) ? first.toUpperCase() : '#';
}

final _letter = RegExp(r'\p{L}', unicode: true);

/// BR-PERSON-09: where each letter first appears in [people] (already in
/// list order), in that order: the A–Z bar's letters and their rows.
Map<String, int> letterStarts(List<Person> people) {
  final starts = <String, int>{};
  for (final (i, p) in people.indexed) {
    starts.putIfAbsent(indexLetter(p), () => i);
  }
  return starts;
}
