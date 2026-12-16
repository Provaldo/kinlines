import 'package:kinlines/features/circles/domain/circle.dart';
import 'package:kinlines/features/contact_methods/domain/contact_method.dart';
import 'package:kinlines/features/dates/domain/important_date.dart';
import 'package:kinlines/features/export/domain/icalendar.dart';
import 'package:kinlines/features/facts/domain/fact.dart';
import 'package:kinlines/features/interactions/domain/interaction.dart';
import 'package:kinlines/features/people/domain/person.dart';
import 'package:kinlines/features/people/domain/person_rules.dart';

/// What can be exported (BR-EXPORT-01), in the screen's order.
enum ExportKind {
  birthdays,
  nameDays,
  otherDates,
  contacts,
  notes,
  interactions,
}

/// Everything an export may read: rows that aren't soft-deleted.
class ExportData {
  const new({
    this.circles = const [],
    this.people = const [],
    this.dates = const [],
    this.methods = const [],
    this.facts = const [],
    this.interactions = const [],
  });

  final List<Circle> circles;

  /// Archived people included; [exportPeople] leaves them out.
  final List<Person> people;
  final List<ImportantDate> dates;
  final List<ContactMethod> methods;
  final List<Fact> facts;
  final List<Interaction> interactions;
}

/// The user's choice on the Export screen.
class ExportChoice {
  const new({
    this.kinds = const {},
    this.circleIds,
    this.includeSensitive = false,
  });

  final Set<ExportKind> kinds;

  /// Null = "All circles".
  final Set<String>? circleIds;

  /// Notes: facts marked sensitive too.
  final bool includeSensitive;
}

/// BR-EXPORT-01: who is exported, sorted as in the People tab
/// (BR-PERSON-03). Archived people never; under "All circles" everyone in a
/// circle that is on; with chosen circles, everyone in them (turned off or
/// not).
List<Person> exportPeople(ExportData data, Set<String>? circleIds) {
  final off = {
    for (final c in data.circles)
      if (c.offAt != null) c.id,
  };
  return sortPeople(
    data.people.where(
      (p) =>
          p.archivedAt == null &&
          (circleIds == null
              ? !off.contains(p.circleId)
              : circleIds.contains(p.circleId)),
    ),
  );
}

/// The dates of each kind group (BR-EXPORT-01): Important dates are every
/// kind but birthdays and name days.
bool dateIsOfKind(DateKind kind, ExportKind export) => switch (export) {
  ExportKind.birthdays => kind == DateKind.birthday,
  ExportKind.nameDays => kind == DateKind.nameDay,
  ExportKind.otherDates =>
    kind != DateKind.birthday && kind != DateKind.nameDay,
  _ => false,
};

bool _isDateKind(ExportKind k) =>
    k == ExportKind.birthdays ||
    k == ExportKind.nameDays ||
    k == ExportKind.otherDates;

/// AC2: how many items each kind would export for [circleIds].
Map<ExportKind, int> exportCounts(
  ExportData data,
  Set<String>? circleIds, {
  bool includeSensitive = false,
}) {
  final people = exportPeople(data, circleIds);
  final ids = {for (final p in people) p.id};
  int datesOf(ExportKind k) => data.dates
      .where((d) => ids.contains(d.personId) && dateIsOfKind(d.kind, k))
      .length;
  return {
    for (final k in ExportKind.values)
      if (_isDateKind(k)) k: datesOf(k),
    ExportKind.contacts: people.length,
    ExportKind.notes: _noteRows(data, people, includeSensitive).length,
    ExportKind.interactions: data.interactions
        .where((i) => ids.contains(i.personId))
        .length,
  };
}

/// The circle chips (F-023 UX): from "All circles" a tap picks just that
/// circle; later taps add or remove one; none left means all again.
Set<String>? toggleCircle(Set<String>? chosen, String circleId) {
  if (chosen == null) return {circleId};
  final next = {...chosen};
  if (!next.remove(circleId)) next.add(circleId);
  return next.isEmpty ? null : next;
}

/// AC2: Export is possible when a ticked kind has something in it.
bool canExport(Map<ExportKind, int> counts, Set<ExportKind> kinds) =>
    kinds.any((k) => (counts[k] ?? 0) > 0);

/// Texts the files need, in the app language (kept out of the domain's
/// imports: the presentation layer fills them in from l10n).
class ExportTexts {
  const new({
    required this.circleName,
    required this.eventTitle,
    required this.notesHeader,
    required this.notesType,
    required this.factType,
    required this.interactionsHeader,
    required this.medium,
    required this.initiator,
  });

  final String Function(Circle circle) circleName;

  /// "Maria's birthday" (BR-EXPORT-02).
  final String Function(ImportantDate date, String person) eventTitle;

  /// person, circle, type, title, text (AC6).
  final List<String> notesHeader;

  /// The type column of a person's Notes field.
  final String notesType;
  final String Function(FactType type) factType;

  /// date, person, circle, how, who reached out, notes (AC11).
  final List<String> interactionsHeader;
  final String Function(Medium medium) medium;

  /// Empty when unknown.
  final String Function(Initiator who) initiator;
}

/// BR-EXPORT-02: the events of the ticked date kinds, person by person.
List<CalendarEvent> calendarEvents(
  ExportData data,
  ExportChoice choice,
  ExportTexts texts,
) {
  final kinds = choice.kinds.where(_isDateKind).toSet();
  if (kinds.isEmpty) return const [];
  final events = <CalendarEvent>[];
  for (final p in exportPeople(data, choice.circleIds)) {
    final name = displayLabel(p);
    for (final d in data.dates) {
      if (d.personId != p.id || !kinds.any((k) => dateIsOfKind(d.kind, k))) {
        continue;
      }
      events.add(
        CalendarEvent(
          dateId: d.id,
          title: texts.eventTitle(d, name),
          date: d.date,
          recurrence: d.recurrence,
        ),
      );
    }
  }
  return events;
}

/// AC6: header, then per person a Notes row (when they have notes) and one
/// row per fact (sensitive ones only when [ExportChoice.includeSensitive]).
List<List<String>> notesRows(
  ExportData data,
  ExportChoice choice,
  ExportTexts texts,
) {
  final circles = {for (final c in data.circles) c.id: c};
  final people = exportPeople(data, choice.circleIds);
  return [
    texts.notesHeader,
    for (final (person, fact) in _noteRows(
      data,
      people,
      choice.includeSensitive,
    ))
      [
        displayLabel(person),
        _circle(circles, person, texts),
        if (fact == null) texts.notesType else texts.factType(fact.type),
        fact?.title ?? '',
        fact?.body ?? person.notes!.trim(),
      ],
  ];
}

/// (person, null) for a Notes field, (person, fact) for a fact.
List<(Person, Fact?)> _noteRows(
  ExportData data,
  List<Person> people,
  bool includeSensitive,
) {
  final facts = [...data.facts]
    ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  return [
    for (final p in people) ...[
      if (p.notes?.trim().isNotEmpty ?? false) (p, null),
      for (final f in facts)
        if (f.personId == p.id && (includeSensitive || !f.sensitive)) (p, f),
    ],
  ];
}

/// AC11: header, then every interaction of the exported people, newest
/// first. [toLocal] turns the stored UTC time into the phone's local time.
List<List<String>> interactionRows(
  ExportData data,
  ExportChoice choice,
  ExportTexts texts, {
  DateTime Function(DateTime utc) toLocal = _toLocal,
}) {
  final circles = {for (final c in data.circles) c.id: c};
  final people = {
    for (final p in exportPeople(data, choice.circleIds)) p.id: p,
  };
  final rows = [
    for (final i in data.interactions)
      if (people[i.personId] case final Person p) (i, p),
  ]..sort((a, b) => b.$1.occurredAt.compareTo(a.$1.occurredAt));
  return [
    texts.interactionsHeader,
    for (final (i, p) in rows)
      [
        exportDateTime(toLocal(i.occurredAt)),
        displayLabel(p),
        _circle(circles, p, texts),
        texts.medium(i.medium),
        texts.initiator(i.initiatedBy),
        i.notes?.trim() ?? '',
      ],
  ];
}

DateTime _toLocal(DateTime utc) => utc.toLocal();

String _circle(Map<String, Circle> circles, Person p, ExportTexts texts) =>
    switch (circles[p.circleId]) {
      final Circle c => texts.circleName(c),
      null => '',
    };

String _two(int n) => n.toString().padLeft(2, '0');

/// `YYYY-MM-DD HH:MM` (AC11).
String exportDateTime(DateTime local) =>
    '${exportDay(local)} ${_two(local.hour)}:${_two(local.minute)}';

/// `YYYY-MM-DD` (BR-EXPORT-03; also in file names).
String exportDay(DateTime local) =>
    '${local.year.toString().padLeft(4, '0')}-${_two(local.month)}-'
    '${_two(local.day)}';

/// The files' names (F-023 UX), by the local day of the export.
String exportFileName(ExportFileKind kind, DateTime localNow) =>
    'kinlines-${kind.stem}-${exportDay(localNow)}.${kind.extension}';

/// One file per format (F-023): the date kinds share the calendar file.
enum ExportFileKind {
  dates('dates', 'ics', 'text/calendar'),
  contacts('contacts', 'vcf', 'text/x-vcard'),
  notes('notes', 'csv', 'text/csv'),
  interactions('interactions', 'csv', 'text/csv');

  new(this.stem, this.extension, this.mimeType);

  final String stem;
  final String extension;
  final String mimeType;
}

/// The files the ticked [kinds] make, in a fixed order. A kind with nothing
/// in it ([counts]) makes no empty file.
List<ExportFileKind> exportFiles(
  Set<ExportKind> kinds,
  Map<ExportKind, int> counts,
) {
  final some = {
    for (final k in kinds)
      if ((counts[k] ?? 0) > 0) k,
  };
  return [
    if (some.any(_isDateKind)) ExportFileKind.dates,
    if (some.contains(ExportKind.contacts)) ExportFileKind.contacts,
    if (some.contains(ExportKind.notes)) ExportFileKind.notes,
    if (some.contains(ExportKind.interactions)) ExportFileKind.interactions,
  ];
}
