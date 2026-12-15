import 'package:clock/clock.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/core/database/app_database.dart';
import 'package:kinlines/features/people/data/drift_people_repository.dart';
import 'package:kinlines/features/people/domain/person.dart';

final _now = DateTime.utc(2026, 11, 23, 9);

void main() {
  late AppDatabase db;
  late DriftPeopleRepository repo;
  late String friends;
  late String family;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    repo = DriftPeopleRepository(db, Clock.fixed(_now));
    final circles = await (db.select(
      db.circles,
    )..orderBy([(c) => OrderingTerm(expression: c.sortOrder)])).get();
    friends = circles[1].id;
    family = circles[2].id;
  });

  tearDown(() => db.close());

  Future<Person> add(
    String first, {
    String? last,
    String? nick,
    String? circle,
  }) => repo.create(
    PersonDraft(
      firstName: first,
      lastName: last,
      displayName: nick,
      circleId: circle ?? friends,
    ),
  );

  Future<List<String>> names({
    PeopleFilter filter = const AllPeople(),
    String search = '',
  }) async => [
    for (final p
        in await repo.watchPeople(filter: filter, search: search).first)
      p.firstName,
  ];

  test('AC1 create stores the person in the chosen circle', () async {
    final p = await add('Ann', circle: family);
    expect(p.circleId, family);
    expect(p.createdAt, _now);
    expect(await names(), ['Ann']);
  });

  test(
    'BR-PERSON-04 search_key is stored and kept in sync on update',
    () async {
      final p = await add('Ελένη', last: 'Παππά');
      Future<String> key() async => (await (db.select(
        db.people,
      )..where((x) => x.id.equals(p.id))).getSingle()).searchKey;
      expect(await key(), 'ελενη παππα');
      await repo.update(
        p.id,
        PersonDraft(firstName: 'Ελένη', displayName: 'Lena', circleId: friends),
      );
      expect(await key(), 'ελενη lena');
    },
  );

  test('AC4 list is sorted ignoring case and accents', () async {
    for (final n in ['Zoe', 'Ελένη', 'ana', 'Ádám']) {
      await add(n);
    }
    expect(await names(), ['Ádám', 'ana', 'Zoe', 'Ελένη']);
  });

  test('AC5 search ignores case/accents and matches word starts', () async {
    await add('Ελένη', last: 'Παππά');
    await add('Nikos');
    expect(await names(search: 'ελενη'), ['Ελένη']);
    expect(await names(search: 'ΕΛΕΝΗ'), ['Ελένη']);
    expect(await names(search: 'pap'), isEmpty);
    expect(await names(search: 'παπ'), ['Ελένη']);
    expect(await names(search: 'λενη'), isEmpty);
    expect(
      await names(search: 'x%_'),
      isEmpty,
      reason: 'symbols split words; no LIKE wildcard',
    );
  });

  test('ISSUE-012 symbols in a name or the query are word breaks', () async {
    await add("'Αλέξανδρος", last: 'Anne-Marie');
    expect(await names(search: 'αλεξανδρος'), ["'Αλέξανδρος"]);
    expect(await names(search: "'αλεξ"), ["'Αλέξανδρος"]);
    expect(await names(search: 'marie'), ["'Αλέξανδρος"]);
  });

  test('AC6 circle filter, combined with search', () async {
    await add('Ann', circle: family);
    await add('Anton');
    await add('Bob', circle: family);
    expect(await names(filter: PeopleInCircle(family)), ['Ann', 'Bob']);
    expect(await names(filter: PeopleInCircle(family), search: 'an'), ['Ann']);
  });

  test('AC7 update changes fields and the stream emits', () async {
    final p = await add('Ann');
    final emissions = repo.watchPerson(p.id).map((x) => x?.lastName);
    final done = expectLater(emissions, emitsInOrder([null, 'Lee']));
    await Future<void>.delayed(Duration.zero);
    await repo.update(
      p.id,
      PersonDraft(firstName: 'Ann', lastName: 'Lee', circleId: friends),
    );
    await done;
  });

  test('AC9 BR-PERSON-05 archived people only show under Archived', () async {
    final p = await add('Ann');
    await add('Bob');
    await repo.setArchived(p.id, archived: true);
    expect(await names(), ['Bob']);
    expect(await names(search: 'ann'), isEmpty);
    expect(await names(filter: const ArchivedPeople()), ['Ann']);
    expect((await repo.watchPerson(p.id).first)!.isArchived, isTrue);

    await repo.setArchived(p.id, archived: false);
    expect(await names(), ['Ann', 'Bob']);
  });

  test('AC10 BR-PERSON-06 delete is soft and can be undone', () async {
    final p = await add('Ann');
    await repo.delete(p.id);
    expect(await names(), isEmpty);
    expect(await repo.watchPerson(p.id).first, isNull);
    final row = await (db.select(
      db.people,
    )..where((x) => x.id.equals(p.id))).getSingle();
    expect(row.deletedAt, _now);

    await repo.undoDelete(p.id);
    expect(await names(), ['Ann']);
  });

  test('AC12 duplicate names are allowed', () async {
    await add('Maria');
    await add('Maria');
    expect(await names(), ['Maria', 'Maria']);
  });

  test(
    'AC16 BR-PERSON-07 favorites first and under the Favorites filter',
    () async {
      await add('Ann');
      final z = await add('Zoe');
      await repo.setFavorite(z.id, favorite: true);
      expect(await names(), ['Zoe', 'Ann']);
      expect(await names(filter: const FavoritePeople()), ['Zoe']);

      await repo.setArchived(z.id, archived: true);
      expect(await names(filter: const FavoritePeople()), isEmpty);
      expect((await repo.watchPerson(z.id).first)!.isFavorite, isTrue);
    },
  );

  test('F-010 linkPhoneContact stores the link and sync time; '
      'BR-CONTACT-02 linked ids exclude deleted people only', () async {
    final ann = await add('Ann');
    final bob = await add('Bob');
    final cy = await add('Cy');
    await repo.linkPhoneContact(ann.id, '5');
    await repo.linkPhoneContact(bob.id, '6');
    await repo.linkPhoneContact(cy.id, '7');
    await repo.setArchived(bob.id, archived: true);
    await repo.delete(cy.id);

    final linked = await repo.watchPerson(ann.id).first;
    expect(linked!.phoneContactId, '5');
    expect(linked.phoneContactSyncedAt, _now);
    expect(await repo.watchLinkedPhoneContactIds().first, {'5', '6'});
  });

  test('editing a person keeps the phone contact link', () async {
    final ann = await add('Ann');
    await repo.linkPhoneContact(ann.id, '5');
    await repo.update(ann.id, PersonDraft(firstName: 'Anna', circleId: family));
    expect((await repo.watchPerson(ann.id).first)!.phoneContactId, '5');
  });
}
