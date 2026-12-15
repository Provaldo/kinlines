import 'package:clock/clock.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/core/database/app_database.dart';
import 'package:kinlines/features/important_people/data/drift_links_repository.dart';
import 'package:kinlines/features/important_people/domain/person_link.dart';
import 'package:kinlines/features/people/data/drift_people_repository.dart';
import 'package:kinlines/features/people/domain/person.dart';

void main() {
  late AppDatabase db;
  late DriftLinksRepository repo;
  late DriftPeopleRepository people;
  late String eleni;
  late String maria;
  late String nikos;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    const clock = Clock();
    repo = DriftLinksRepository(db, clock);
    people = DriftPeopleRepository(db, clock);
    final circle = (await db.select(db.circles).get()).first.id;
    Future<String> add(String n) async =>
        (await people.create(PersonDraft(firstName: n, circleId: circle))).id;
    eleni = await add('Eleni');
    maria = await add('Maria');
    nikos = await add('Nikos');
  });

  tearDown(() => db.close());

  Future<List<ImportantPersonEntry>> entries(String id) =>
      repo.watchEntries(id).first;

  test('AC7 a link to a person shows on both profiles', () async {
    final link = await repo.create(
      eleni,
      LinkDraft(relation: Relation.sibling, relatedPersonId: maria),
    );
    expect(await entries(eleni), [
      ImportantPersonEntry(
        linkId: link.id,
        relation: Relation.sibling,
        relatedPersonId: maria,
      ),
    ]);
    expect(await entries(maria), [
      ImportantPersonEntry(
        linkId: link.id,
        relation: Relation.sibling,
        relatedPersonId: eleni,
        isReverse: true,
      ),
    ]);
  });

  test('AC8 boss shows as employee on the other side', () async {
    await repo.create(
      nikos,
      LinkDraft(relation: Relation.boss, relatedPersonId: eleni),
    );
    expect((await entries(eleni)).single.relation, Relation.employee);
  });

  test('AC9 a free-text link shows only on its owner', () async {
    await repo.create(
      eleni,
      const LinkDraft(relation: Relation.pet, name: 'Luna', notes: 'Cat'),
    );
    final e = (await entries(eleni)).single;
    expect((e.name, e.notes, e.relatedPersonId), ('Luna', 'Cat', null));
    expect(await entries(maria), isEmpty);
  });

  test(
    'AC11 BR-LINK-04 links to a deleted person hide and return on undo',
    () async {
      await repo.create(
        eleni,
        LinkDraft(relation: Relation.friend, relatedPersonId: maria),
      );
      await people.delete(maria);
      expect(await entries(eleni), isEmpty);
      await people.undoDelete(maria);
      expect(await entries(eleni), hasLength(1));

      // Owner deleted: the reverse side hides too.
      await people.delete(eleni);
      expect(await entries(maria), isEmpty);
    },
  );

  test('archived people stay linked', () async {
    await repo.create(
      eleni,
      LinkDraft(relation: Relation.friend, relatedPersonId: maria),
    );
    await people.setArchived(maria, archived: true);
    expect(await entries(eleni), hasLength(1));
  });

  test('update, delete and undo', () async {
    final link = await repo.create(
      eleni,
      LinkDraft(relation: Relation.friend, relatedPersonId: maria),
    );
    await repo.update(
      link.id,
      LinkDraft(
        relation: Relation.partner,
        relatedPersonId: maria,
        notes: 'Since 2020',
      ),
    );
    expect((await entries(maria)).single.relation, Relation.partner);

    await repo.delete(link.id);
    expect(await entries(eleni), isEmpty);
    expect(await repo.linksTouching(maria), isEmpty);
    await repo.undoDelete(link.id);
    expect(await entries(eleni), hasLength(1));
  });

  test('linksTouching returns both directions', () async {
    await repo.create(
      eleni,
      LinkDraft(relation: Relation.sibling, relatedPersonId: maria),
    );
    await repo.create(
      nikos,
      LinkDraft(relation: Relation.boss, relatedPersonId: maria),
    );
    await repo.create(
      nikos,
      const LinkDraft(relation: Relation.pet, name: 'Rex'),
    );
    expect(await repo.linksTouching(maria), hasLength(2));
  });

  test(
    'AC11 an open profile updates when the other person is deleted',
    () async {
      await repo.create(
        eleni,
        LinkDraft(relation: Relation.friend, relatedPersonId: maria),
      );
      final counts = repo.watchEntries(eleni).map((e) => e.length);
      final done = expectLater(counts, emitsInOrder([1, 0, 1]));
      await Future<void>.delayed(Duration.zero);
      await people.delete(maria);
      await Future<void>.delayed(Duration.zero);
      await people.undoDelete(maria);
      await done;
    },
  );
}
