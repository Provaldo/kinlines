import 'package:clock/clock.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/core/database/app_database.dart';
import 'package:kinlines/features/dates/data/drift_dates_repository.dart';
import 'package:kinlines/features/dates/domain/important_date.dart';
import 'package:kinlines/features/people/data/drift_people_repository.dart';
import 'package:kinlines/features/people/domain/person.dart';

void main() {
  late AppDatabase db;
  late DriftDatesRepository repo;
  late DriftPeopleRepository people;
  late String ann;
  late String bob;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    const clock = Clock();
    repo = DriftDatesRepository(db, clock);
    people = DriftPeopleRepository(db, clock);
    final circle = (await db.select(db.circles).get()).first.id;
    ann = (await people.create(PersonDraft(firstName: 'Ann', circleId: circle)))
        .id;
    bob = (await people.create(PersonDraft(firstName: 'Bob', circleId: circle)))
        .id;
  });

  tearDown(() => db.close());

  Future<List<ImportantDate>> datesOf(String id) => repo.watchDates(id).first;

  test('AC1 AC2 dates are stored in the canonical format', () async {
    final withYear = await repo.create(
      ann,
      const DateDraft(
        kind: DateKind.birthday,
        date: StoredDate(3, 14, year: 1996),
      ),
    );
    final noYear = await repo.create(
      bob,
      const DateDraft(kind: DateKind.nameDay, date: StoredDate(1, 7)),
    );
    final rows = await db.select(db.importantDates).get();
    expect(
      {for (final r in rows) r.id: r.date},
      {withYear.id: '1996-03-14', noYear.id: '--01-07'},
    );
    expect(rows.firstWhere((r) => r.id == noYear.id).kind, 'name_day');
    expect(
      (await datesOf(ann)).single.date,
      const StoredDate(3, 14, year: 1996),
    );
  });

  test("a person's dates come back by month and day", () async {
    await repo.create(
      ann,
      const DateDraft(kind: DateKind.anniversary, date: StoredDate(9, 1)),
    );
    await repo.create(
      ann,
      const DateDraft(kind: DateKind.birthday, date: StoredDate(3, 14)),
    );
    expect((await datesOf(ann)).map((d) => d.kind), [
      DateKind.birthday,
      DateKind.anniversary,
    ]);
  });

  test(
    'AC8 BR-DATE-05 active dates exclude archived and deleted people',
    () async {
      await repo.create(
        ann,
        const DateDraft(kind: DateKind.birthday, date: StoredDate(3, 14)),
      );
      await repo.create(
        bob,
        const DateDraft(kind: DateKind.birthday, date: StoredDate(4, 1)),
      );
      Future<List<String>> owners() async => [
        for (final (_, p) in await repo.watchActiveDates().first) p.firstName,
      ];
      expect(await owners(), unorderedEquals(['Ann', 'Bob']));

      await people.setArchived(ann, archived: true);
      expect(await owners(), ['Bob']);
      await people.delete(bob);
      expect(await owners(), isEmpty);
    },
  );

  test('active dates update when a person is archived (reactive)', () async {
    await repo.create(
      ann,
      const DateDraft(kind: DateKind.birthday, date: StoredDate(3, 14)),
    );
    final counts = repo.watchActiveDates().map((l) => l.length);
    final done = expectLater(counts, emitsInOrder([1, 0]));
    await Future<void>.delayed(Duration.zero);
    await people.setArchived(ann, archived: true);
    await done;
  });

  test('AC10 BR-DATE-06 update, soft delete and undo', () async {
    final d = await repo.create(
      ann,
      const DateDraft(
        kind: DateKind.custom,
        label: 'Exam',
        date: StoredDate(6, 1, year: 2027),
        recurrence: Recurrence.none,
      ),
    );
    await repo.update(
      d.id,
      const DateDraft(
        kind: DateKind.custom,
        label: 'Final exam',
        date: StoredDate(6, 2, year: 2027),
        recurrence: Recurrence.none,
      ),
    );
    final updated = (await datesOf(ann)).single;
    expect(
      (updated.label, updated.date.day, updated.recurrence),
      ('Final exam', 2, Recurrence.none),
    );

    await repo.delete(d.id);
    expect(await datesOf(ann), isEmpty);
    await repo.undoDelete(d.id);
    expect(await datesOf(ann), hasLength(1));
  });
}
