import 'package:clock/clock.dart';
import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/core/database/app_database.dart';
import 'package:kinlines/features/circles/data/drift_circles_repository.dart';
import 'package:kinlines/features/circles/domain/circle.dart';
import 'package:kinlines/features/circles/domain/circles_repository.dart';

final _now = DateTime.utc(2026, 11, 23, 9);
var _personSeq = 0;

void main() {
  late AppDatabase db;
  late DriftCirclesRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = DriftCirclesRepository(db, Clock.fixed(_now));
  });

  tearDown(() => db.close());

  Future<List<CircleWithCount>> current() => repo.watchCircles().first;

  Future<String> addPerson(
    String circleId, {
    bool archived = false,
    bool deleted = false,
  }) async {
    final id = 'person-${_personSeq++}';
    await db
        .into(db.people)
        .insert(
          PeopleCompanion.insert(
            id: id,
            circleId: circleId,
            firstName: 'Test',
            createdAt: _now,
            updatedAt: _now,
            archivedAt: Value(archived ? _now : null),
            deletedAt: Value(deleted ? _now : null),
          ),
        );
    return id;
  }

  Future<String> circleOf(String personId) async => (await (db.select(
    db.people,
  )..where((p) => p.id.equals(personId))).getSingle()).circleId;

  test('AC1 BR-CIRCLE-05 fresh database has the 7 defaults in order', () async {
    final circles = await current();
    expect(circles.map((c) => c.circle.defaultKey), DefaultCircle.values);
    expect(circles.map((c) => c.circle.color), [
      for (final d in DefaultCircle.values) d.color,
    ]);
    expect(
      circles.every((c) => c.circle.name == null && c.peopleCount == 0),
      isTrue,
    );
  });

  test('AC3 BR-CIRCLE-06 create appends last with the chosen color', () async {
    final created = await repo.create(
      name: 'Dance crew',
      color: CircleColor.mint,
    );
    final circles = await current();
    expect(circles.last.circle, created);
    expect(created.name, 'Dance crew');
    expect(created.color, CircleColor.mint);
    expect(created.sortOrder, 7);
  });

  test('AC5 rename sets the user name on a default circle', () async {
    final family = (await current())[2].circle;
    await repo.rename(family.id, 'Οικογένεια');
    expect((await current())[2].circle.name, 'Οικογένεια');
  });

  test('AC6 recolor changes the color', () async {
    final first = (await current()).first.circle;
    await repo.recolor(first.id, CircleColor.rose);
    expect((await current()).first.circle.color, CircleColor.rose);
  });

  test('AC7 reorder persists the given order', () async {
    final ids = (await current()).map((c) => c.circle.id).toList();
    final reordered = [ids.last, ...ids.take(ids.length - 1)];
    await repo.reorder(reordered);
    expect((await current()).map((c) => c.circle.id), reordered);
  });

  test('people counts include archived but not deleted people', () async {
    final friends = (await current())[1].circle;
    await addPerson(friends.id);
    await addPerson(friends.id, archived: true);
    await addPerson(friends.id, deleted: true);
    expect((await current())[1].peopleCount, 2);
  });

  test(
    'AC8 deleting an empty circle hides it; undo restores it in place',
    () async {
      final before = await current();
      final romantic = before[3].circle;

      final deletion = await repo.delete(romantic.id);
      expect(
        (await current()).map((c) => c.circle.id),
        isNot(contains(romantic.id)),
      );

      await repo.undoDelete(deletion);
      final after = await current();
      expect(after.map((c) => c.circle), before.map((c) => c.circle));
    },
  );

  test(
    'AC9 BR-CIRCLE-02 deleting a circle with people requires a target',
    () async {
      final family = (await current())[2].circle;
      await addPerson(family.id);
      expect(
        () => repo.delete(family.id),
        throwsA(isA<MoveTargetRequiredException>()),
      );
    },
  );

  test(
    'AC9 people move to the target and undo moves exactly them back',
    () async {
      final circles = await current();
      final family = circles[2].circle;
      final friends = circles[1].circle;
      final p1 = await addPerson(family.id);
      final p2 = await addPerson(family.id, archived: true);

      final deletion = await repo.delete(family.id, moveTo: friends.id);
      expect(await circleOf(p1), friends.id);
      expect(await circleOf(p2), friends.id);
      expect(deletion.movedPersonIds, unorderedEquals([p1, p2]));

      // Someone added to Friends afterwards must stay in Friends after undo.
      final later = await addPerson(friends.id);
      await repo.undoDelete(deletion);
      expect(await circleOf(p1), family.id);
      expect(await circleOf(p2), family.id);
      expect(await circleOf(later), friends.id);
    },
  );

  test('AC10 BR-CIRCLE-04 the last circle cannot be deleted', () async {
    final circles = await current();
    for (final c in circles.skip(1)) {
      await repo.delete(c.circle.id);
    }
    expect(
      () => repo.delete(circles.first.circle.id),
      throwsA(isA<LastCircleException>()),
    );
  });

  test('writes stamp updatedAt with the injected clock (UTC)', () async {
    final first = (await current()).first.circle;
    final later = DateTime.utc(2027);
    await DriftCirclesRepository(db, Clock.fixed(later)).rename(first.id, 'X');
    final row = await (db.select(
      db.circles,
    )..where((c) => c.id.equals(first.id))).getSingle();
    expect(row.updatedAt, later);
  });

  test('watchCircles emits again after a change', () async {
    final emissions = repo.watchCircles().map((l) => l.length);
    final done = expectLater(emissions, emitsInOrder([7, 8]));
    await Future<void>.delayed(Duration.zero);
    await repo.create(name: 'New', color: CircleColor.mint);
    await done;
  });

  group('F-020 off and paused', () {
    test(
      'BR-CIRCLE-08 turn off and on; off circles are still listed',
      () async {
        final family = (await current())[2].circle;
        await repo.setOff(family.id, off: true);
        final off = (await current())[2].circle;
        expect(off.isOff, isTrue);
        expect(off.offAt, _now.toUtc());
        await repo.setOff(family.id, off: false);
        expect((await current())[2].circle.isOff, isFalse);
      },
    );

    test('BR-CIRCLE-08 the last circle that is on cannot be turned off or '
        'deleted', () async {
      final circles = [for (final c in await current()) c.circle];
      for (final c in circles.skip(1)) {
        await repo.setOff(c.id, off: true);
      }
      expect(
        () => repo.setOff(circles.first.id, off: true),
        throwsA(isA<LastCircleException>()),
      );
      expect(
        () => repo.delete(circles.first.id),
        throwsA(isA<LastCircleException>()),
      );
    });

    test(
      'BR-CIRCLE-09 pause and resume; independent of off (BR-CIRCLE-10)',
      () async {
        final family = (await current())[2].circle;
        await repo.setPaused(family.id, paused: true);
        await repo.setOff(family.id, off: true);
        var c = (await current())[2].circle;
        expect((c.isPaused, c.isOff), (true, true));
        await repo.setPaused(family.id, paused: false);
        c = (await current())[2].circle;
        expect((c.isPaused, c.isOff), (false, true));
      },
    );
  });
}
