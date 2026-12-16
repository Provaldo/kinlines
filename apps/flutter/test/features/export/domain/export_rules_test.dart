import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/features/circles/domain/circle.dart';
import 'package:kinlines/features/dates/domain/important_date.dart';
import 'package:kinlines/features/export/domain/export_rules.dart';
import 'package:kinlines/features/facts/domain/fact.dart';
import 'package:kinlines/features/interactions/domain/interaction.dart';
import 'package:kinlines/features/people/domain/person.dart';

final _t0 = DateTime.utc(2026);

Circle _circle(String id, {String? name, DateTime? offAt}) => Circle(
  id: id,
  name: name ?? id,
  color: CircleColor.sky,
  sortOrder: 0,
  offAt: offAt,
);

Person _person(
  String id,
  String circleId, {
  String? first,
  String? notes,
  DateTime? archivedAt,
}) => Person(
  id: id,
  circleId: circleId,
  firstName: first ?? id,
  createdAt: _t0,
  notes: notes,
  archivedAt: archivedAt,
);

ImportantDate _date(
  String id,
  String personId,
  DateKind kind, {
  String date = '1990-03-14',
  String? label,
}) => ImportantDate(
  id: id,
  personId: personId,
  kind: kind,
  date: StoredDate.parse(date),
  label: label,
);

Fact _fact(
  String id,
  String personId, {
  bool sensitive = false,
  int order = 0,
  String? title,
}) => Fact(
  id: id,
  personId: personId,
  type: FactType.like,
  body: 'body $id',
  title: title,
  sensitive: sensitive,
  createdAt: _t0.add(Duration(minutes: order)),
);

Interaction _interaction(String id, String personId, DateTime at) =>
    Interaction(
      id: id,
      personId: personId,
      medium: Medium.call,
      occurredAt: at,
      createdAt: at,
      initiatedBy: Initiator.me,
      notes: 'notes $id',
    );

final _texts = ExportTexts(
  circleName: (c) => 'circle ${c.name}',
  eventTitle: (d, name) => "$name's ${d.label ?? d.kind.key}",
  notesHeader: const ['person', 'circle', 'type', 'title', 'text'],
  notesType: 'Notes',
  factType: (t) => 'fact ${t.key}',
  interactionsHeader: const ['date', 'person', 'circle', 'how', 'who', 'notes'],
  medium: (m) => 'medium ${m.key}',
  initiator: (i) => i == Initiator.unknown ? '' : 'by ${i.name}',
);

void main() {
  final data = ExportData(
    circles: [
      _circle('friends'),
      _circle('family'),
      _circle('old', offAt: _t0),
    ],
    people: [
      _person('ann', 'friends', first: 'Ann', notes: '  Likes tea  '),
      _person('bob', 'family', first: 'Bob'),
      _person('cid', 'old', first: 'Cid'),
      _person('dan', 'friends', first: 'Dan', archivedAt: _t0),
    ],
    dates: [
      _date('d1', 'ann', DateKind.birthday),
      _date('d2', 'ann', DateKind.nameDay, date: '--01-07'),
      _date('d3', 'bob', DateKind.anniversary),
      _date('d4', 'bob', DateKind.custom, label: 'Exam'),
      _date('d5', 'cid', DateKind.birthday),
      _date('d6', 'dan', DateKind.birthday),
    ],
    facts: [
      _fact('f2', 'ann', order: 2, title: 'Food'),
      _fact('f1', 'ann', order: 1),
      _fact('f3', 'ann', sensitive: true, order: 3),
      _fact('f4', 'dan'),
    ],
    interactions: [
      _interaction('i1', 'ann', DateTime.utc(2026, 5, 1, 8, 30)),
      _interaction('i2', 'bob', DateTime.utc(2026, 6, 2, 18, 5)),
      _interaction('i3', 'cid', DateTime.utc(2026, 7, 3)),
      _interaction('i4', 'dan', DateTime.utc(2026, 8, 4)),
    ],
  );

  List<String> ids(Set<String>? circles) => [
    for (final p in exportPeople(data, circles)) p.id,
  ];

  group('BR-EXPORT-01 which people', () {
    test('all circles: archived people and turned-off circles left out', () {
      expect(ids(null), ['ann', 'bob']);
    });

    test('chosen circles: only their people (AC3)', () {
      expect(ids({'family'}), ['bob']);
    });

    test('a turned-off circle chosen on purpose is exported (AC12)', () {
      expect(ids({'old'}), ['cid']);
      expect(ids({'friends', 'old'}), ['ann', 'cid']);
    });

    test('archived people never (AC12)', () {
      expect(ids({'friends'}), ['ann']);
    });
  });

  group('counts (AC2, AC3)', () {
    test('per kind for all circles', () {
      expect(exportCounts(data, null), {
        ExportKind.birthdays: 1,
        ExportKind.nameDays: 1,
        ExportKind.otherDates: 2,
        ExportKind.contacts: 2,
        ExportKind.notes: 3,
        ExportKind.interactions: 2,
      });
    });

    test('follow the circle choice and the sensitive tick', () {
      final family = exportCounts(data, {'family'});
      expect(family[ExportKind.birthdays], 0);
      expect(family[ExportKind.otherDates], 2);
      expect(family[ExportKind.notes], 0);
      expect(
        exportCounts(data, null, includeSensitive: true)[ExportKind.notes],
        4,
      );
    });

    test('Export needs a ticked kind with a count above zero', () {
      final family = exportCounts(data, {'family'});
      expect(canExport(family, {}), isFalse);
      expect(canExport(family, {ExportKind.birthdays}), isFalse);
      expect(
        canExport(family, {ExportKind.birthdays, ExportKind.otherDates}),
        isTrue,
      );
    });
  });

  test('circle chips: one, then more, none left = all', () {
    expect(toggleCircle(null, 'a'), {'a'});
    expect(toggleCircle({'a'}, 'b'), {'a', 'b'});
    expect(toggleCircle({'a', 'b'}, 'a'), {'b'});
    expect(toggleCircle({'a'}, 'a'), isNull);
  });

  group('BR-EXPORT-02 calendar events', () {
    test('only the ticked kinds of the exported people', () {
      final events = calendarEvents(
        data,
        const ExportChoice(kinds: {ExportKind.birthdays, ExportKind.contacts}),
        _texts,
      );
      expect([for (final e in events) e.dateId], ['d1']);
      expect(events.single.title, "Ann's birthday");
    });

    test('Important dates are every other kind', () {
      final events = calendarEvents(
        data,
        const ExportChoice(kinds: {ExportKind.otherDates}),
        _texts,
      );
      expect(
        [for (final e in events) e.title],
        ["Bob's anniversary", "Bob's Exam"],
      );
    });
  });

  group('BR-EXPORT-03 notes (AC6)', () {
    test('a Notes row, then facts in the order they were added', () {
      final rows = notesRows(
        data,
        const ExportChoice(kinds: {ExportKind.notes}),
        _texts,
      );
      expect(rows, [
        ['person', 'circle', 'type', 'title', 'text'],
        ['Ann', 'circle friends', 'Notes', '', 'Likes tea'],
        ['Ann', 'circle friends', 'fact like', '', 'body f1'],
        ['Ann', 'circle friends', 'fact like', 'Food', 'body f2'],
      ]);
    });

    test('sensitive facts only when ticked', () {
      final rows = notesRows(
        data,
        const ExportChoice(kinds: {ExportKind.notes}, includeSensitive: true),
        _texts,
      );
      expect(rows.last, ['Ann', 'circle friends', 'fact like', '', 'body f3']);
    });
  });

  group('BR-EXPORT-03 interactions (AC11)', () {
    test('newest first, local date and time, texts in the app language', () {
      final rows = interactionRows(
        data,
        const ExportChoice(kinds: {ExportKind.interactions}),
        _texts,
        toLocal: (utc) => utc,
      );
      expect(rows, [
        ['date', 'person', 'circle', 'how', 'who', 'notes'],
        [
          '2026-06-02 18:05',
          'Bob',
          'circle family',
          'medium call',
          'by me',
          'notes i2',
        ],
        [
          '2026-05-01 08:30',
          'Ann',
          'circle friends',
          'medium call',
          'by me',
          'notes i1',
        ],
      ]);
    });
  });

  group('files', () {
    final counts = exportCounts(data, {'family'});

    test('one file per format, none for an empty kind', () {
      expect(
        exportFiles({
          ExportKind.birthdays,
          ExportKind.otherDates,
          ExportKind.notes,
          ExportKind.contacts,
        }, counts),
        [ExportFileKind.dates, ExportFileKind.contacts],
      );
    });

    test('names carry the local day', () {
      final day = DateTime(2026, 12, 3, 23, 59);
      expect(
        exportFileName(ExportFileKind.dates, day),
        'kinlines-dates-2026-12-03.ics',
      );
      expect(
        exportFileName(ExportFileKind.contacts, day),
        'kinlines-contacts-2026-12-03.vcf',
      );
      expect(
        exportFileName(ExportFileKind.notes, day),
        'kinlines-notes-2026-12-03.csv',
      );
      expect(
        exportFileName(ExportFileKind.interactions, day),
        'kinlines-interactions-2026-12-03.csv',
      );
    });
  });
}
