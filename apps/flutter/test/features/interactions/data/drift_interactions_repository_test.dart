import 'package:clock/clock.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/core/database/app_database.dart';
import 'package:kinlines/features/interactions/data/drift_interactions_repository.dart';
import 'package:kinlines/features/interactions/domain/interaction.dart';
import 'package:kinlines/features/people/data/drift_people_repository.dart';
import 'package:kinlines/features/people/domain/person.dart';

void main() {
  late AppDatabase db;
  late DriftInteractionsRepository repo;
  late String ann;
  late String bob;
  var now = DateTime.utc(2027, 3, 10, 12);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    repo = DriftInteractionsRepository(db, Clock(() => now));
    final people = DriftPeopleRepository(db, const Clock());
    final circle = (await db.select(db.circles).get()).first.id;
    ann = (await people.create(PersonDraft(firstName: 'Ann', circleId: circle)))
        .id;
    bob = (await people.create(PersonDraft(firstName: 'Bob', circleId: circle)))
        .id;
  });

  tearDown(() => db.close());

  InteractionDraft draft(DateTime at, {String? notes}) => InteractionDraft(
    medium: Medium.inPerson,
    occurredAt: at,
    initiatedBy: Initiator.them,
    notes: notes,
  );

  test('AC1 stores medium, time (UTC), who and notes', () async {
    final i = await repo.create(
      ann,
      draft(DateTime.utc(2027, 3, 9, 18, 40), notes: 'Coffee'),
    );
    final row = await (db.select(
      db.interactions,
    )..where((x) => x.id.equals(i.id))).getSingle();
    expect(
      (row.medium, row.initiatedBy, row.notes),
      ('in_person', 'them', 'Coffee'),
    );
    expect(row.occurredAt, DateTime.utc(2027, 3, 9, 18, 40));
    expect((await repo.watchTimeline(ann).first).single, i);
  });

  test('AC5 timeline is newest first and per person', () async {
    final older = await repo.create(ann, draft(DateTime.utc(2027, 1, 5)));
    final newer = await repo.create(ann, draft(DateTime.utc(2027, 3)));
    await repo.create(bob, draft(DateTime.utc(2027, 2)));
    expect(await repo.watchTimeline(ann).first, [newer, older]);
  });

  test('AC8 last contacted per person, ignoring deleted ones', () async {
    await repo.create(ann, draft(DateTime.utc(2027, 1, 5)));
    final latest = await repo.create(ann, draft(DateTime.utc(2027, 3)));
    await repo.create(bob, draft(DateTime.utc(2027, 2)));
    expect(await repo.watchLastContacted().first, {
      ann: DateTime.utc(2027, 3),
      bob: DateTime.utc(2027, 2),
    });

    await repo.delete(latest.id);
    expect(
      (await repo.watchLastContacted().first)[ann],
      DateTime.utc(2027, 1, 5),
    );
  });

  test('AC11 last contacted updates reactively', () async {
    final values = repo.watchLastContacted().map((m) => m[ann]);
    final done = expectLater(
      values,
      emitsInOrder([null, DateTime.utc(2027, 3, 9)]),
    );
    await Future<void>.delayed(Duration.zero);
    await repo.create(ann, draft(DateTime.utc(2027, 3, 9)));
    await done;
  });

  test('AC7 update, soft delete and undo', () async {
    final i = await repo.create(ann, draft(DateTime.utc(2027, 3)));
    now = now.add(const Duration(hours: 1));
    await repo.update(
      i.id,
      InteractionDraft(
        medium: Medium.videoCall,
        occurredAt: DateTime.utc(2027, 3, 2),
        initiatedBy: Initiator.me,
        notes: 'Talked about the trip',
      ),
    );
    final updated = (await repo.watchTimeline(ann).first).single;
    expect(
      (updated.medium, updated.initiatedBy, updated.notes),
      (Medium.videoCall, Initiator.me, 'Talked about the trip'),
    );

    await repo.delete(i.id);
    expect(await repo.watchTimeline(ann).first, isEmpty);
    await repo.undoDelete(i.id);
    expect(await repo.watchTimeline(ann).first, hasLength(1));
  });

  test('F-016 people contacted in [from, to)', () async {
    await repo.create(ann, draft(DateTime.utc(2027, 3, 1, 9)));
    await repo.create(bob, draft(DateTime.utc(2027, 3, 8)));
    final deleted = await repo.create(bob, draft(DateTime.utc(2027, 3, 2)));
    await repo.delete(deleted.id);
    expect(
      await repo
          .watchContactedBetween(
            DateTime.utc(2027, 3),
            DateTime.utc(2027, 3, 8),
          )
          .first,
      {ann},
    );
  });
}
