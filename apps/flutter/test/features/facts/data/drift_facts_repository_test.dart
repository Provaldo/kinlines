import 'package:clock/clock.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/core/database/app_database.dart';
import 'package:kinlines/features/facts/data/drift_facts_repository.dart';
import 'package:kinlines/features/facts/domain/fact.dart';
import 'package:kinlines/features/people/data/drift_people_repository.dart';
import 'package:kinlines/features/people/domain/person.dart';

void main() {
  late AppDatabase db;
  late DriftFactsRepository repo;
  late String personId;
  var now = DateTime.utc(2026, 11, 23);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    repo = DriftFactsRepository(db, Clock(() => now));
    final circle = (await db.select(db.circles).get()).first.id;
    personId = (await DriftPeopleRepository(
      db,
      const Clock(),
    ).create(PersonDraft(firstName: 'Ann', circleId: circle))).id;
  });

  tearDown(() => db.close());

  Future<List<Fact>> facts() => repo.watchFacts(personId).first;

  test('AC1 create stores type, title, text, pinned, sensitive', () async {
    final f = await repo.create(
      personId,
      const FactDraft(
        type: FactType.health,
        title: 'Allergy',
        body: 'Penicillin',
        sensitive: true,
      ),
    );
    expect(await facts(), [f]);
    expect(f.type, FactType.health);
    expect(f.sensitive, isTrue);
    final row = await (db.select(
      db.facts,
    )..where((x) => x.id.equals(f.id))).getSingle();
    expect(row.type, 'health');
  });

  test('AC3 BR-FACT-02 facts come back sorted', () async {
    final like = await repo.create(
      personId,
      const FactDraft(type: FactType.like, body: 'Jazz'),
    );
    now = now.add(const Duration(days: 1));
    final pinned = await repo.create(
      personId,
      const FactDraft(type: FactType.fear, body: 'Heights', pinned: true),
    );
    final nickname = await repo.create(
      personId,
      const FactDraft(type: FactType.nickname, body: 'Annie'),
    );
    expect(await facts(), [pinned, nickname, like]);
  });

  test('AC6 update and soft delete with undo', () async {
    final f = await repo.create(
      personId,
      const FactDraft(type: FactType.dream, body: 'Fly'),
    );
    await repo.update(
      f.id,
      const FactDraft(type: FactType.dream, body: 'Fly a plane', pinned: true),
    );
    expect((await facts()).single.body, 'Fly a plane');
    expect((await facts()).single.pinned, isTrue);

    await repo.delete(f.id);
    expect(await facts(), isEmpty);
    final row = await (db.select(
      db.facts,
    )..where((x) => x.id.equals(f.id))).getSingle();
    expect(row.deletedAt, isNotNull);

    await repo.undoDelete(f.id);
    expect(await facts(), hasLength(1));
  });

  test('facts of another person are not listed', () async {
    final circle = (await db.select(db.circles).get()).first.id;
    final bob = await DriftPeopleRepository(
      db,
      const Clock(),
    ).create(PersonDraft(firstName: 'Bob', circleId: circle));
    await repo.create(
      bob.id,
      const FactDraft(type: FactType.like, body: 'Tea'),
    );
    expect(await facts(), isEmpty);
  });
}
