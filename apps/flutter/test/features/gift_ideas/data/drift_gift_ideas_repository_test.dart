import 'package:clock/clock.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/core/database/app_database.dart';
import 'package:kinlines/features/gift_ideas/data/drift_gift_ideas_repository.dart';
import 'package:kinlines/features/people/data/drift_people_repository.dart';
import 'package:kinlines/features/people/domain/person.dart';

void main() {
  late AppDatabase db;
  late DriftGiftIdeasRepository repo;
  late DriftPeopleRepository people;
  late String ann;
  late String bob;
  final now = DateTime.utc(2026, 12, 5, 10);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    repo = DriftGiftIdeasRepository(db, Clock.fixed(now));
    people = DriftPeopleRepository(db, Clock.fixed(now));
    final circle = (await db.select(db.circles).get()).first.id;
    ann = (await people.create(PersonDraft(firstName: 'Ann', circleId: circle)))
        .id;
    bob = (await people.create(PersonDraft(firstName: 'Bob', circleId: circle)))
        .id;
  });

  tearDown(() => db.close());

  test('AC1 create, mark given on a day, and back to an idea', () async {
    final g = await repo.create(ann, 'Hiking boots');
    expect((await repo.watchIdeas(ann).first).single.text, 'Hiking boots');

    await repo.setGiven(g.id, DateTime.utc(2026, 5, 12));
    expect(
      (await repo.watchIdeas(ann).first).single.givenOn,
      DateTime.utc(2026, 5, 12),
    );
    final row = await db.select(db.giftIdeas).getSingle();
    expect(row.givenOn, '2026-05-12');

    await repo.setGiven(g.id, null);
    expect((await repo.watchIdeas(ann).first).single.givenOn, isNull);
  });

  test('updateText changes the text', () async {
    final g = await repo.create(ann, 'Boots');
    await repo.updateText(g.id, 'Hiking boots');
    expect((await repo.watchIdeas(ann).first).single.text, 'Hiking boots');
  });

  test('AC4 soft delete with undo', () async {
    final g = await repo.create(ann, 'Scarf');
    await repo.delete(g.id);
    expect(await repo.watchIdeas(ann).first, isEmpty);
    expect((await db.select(db.giftIdeas).getSingle()).deletedAt, isNotNull);
    await repo.undoDelete(g.id);
    expect(await repo.watchIdeas(ann).first, hasLength(1));
  });

  test('watchAll has everyone but deleted ideas and deleted people', () async {
    await repo.create(ann, 'Scarf');
    final tea = await repo.create(bob, 'Tea');
    await repo.create(bob, 'Book');
    await repo.delete(tea.id);
    expect(
      (await repo.watchAll().first).map((i) => i.text),
      unorderedEquals(['Scarf', 'Book']),
    );

    await people.delete(bob);
    expect((await repo.watchAll().first).map((i) => i.text), ['Scarf']);
  });
}
