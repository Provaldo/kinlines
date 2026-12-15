import 'package:clock/clock.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/core/database/app_database.dart';
import 'package:kinlines/core/utils/day_time.dart';
import 'package:kinlines/features/follow_ups/data/drift_follow_ups_repository.dart';
import 'package:kinlines/features/follow_ups/domain/follow_up.dart';
import 'package:kinlines/features/interactions/data/drift_interactions_repository.dart';
import 'package:kinlines/features/interactions/domain/interaction.dart';
import 'package:kinlines/features/people/data/drift_people_repository.dart';
import 'package:kinlines/features/people/domain/person.dart';

void main() {
  late AppDatabase db;
  late DriftFollowUpsRepository repo;
  late DriftPeopleRepository people;
  late String ann;
  late String bob;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    const clock = Clock();
    repo = DriftFollowUpsRepository(db, clock);
    people = DriftPeopleRepository(db, clock);
    final circle = (await db.select(db.circles).get()).first.id;
    ann = (await people.create(PersonDraft(firstName: 'Ann', circleId: circle)))
        .id;
    bob = (await people.create(PersonDraft(firstName: 'Bob', circleId: circle)))
        .id;
  });

  tearDown(() => db.close());

  FollowUpDraft draft(int day, {String? topics, bool notify = true}) =>
      FollowUpDraft(
        dueDate: DateTime.utc(2027, 3, day),
        topics: topics,
        notify: notify,
      );

  test('AC1 stores the day as YYYY-MM-DD, topics and notify', () async {
    final f = await repo.create(
      ann,
      draft(17, topics: 'Ask about the exam', notify: false),
    );
    final row = await (db.select(
      db.followUps,
    )..where((x) => x.id.equals(f.id))).getSingle();
    expect(
      (row.dueDate, row.topics, row.notify, row.status),
      ('2027-03-17', 'Ask about the exam', false, 'open'),
    );
    expect((await repo.watchOpen(ann).first).single, f);
  });

  test('BR-REM-06 notify is Yes by default', () async {
    final f = await repo.create(ann, draft(17));
    expect(f.notify, isTrue);
  });

  test('open follow-ups of a person, earliest first', () async {
    final later = await repo.create(ann, draft(20));
    final sooner = await repo.create(ann, draft(12));
    await repo.create(bob, draft(11));
    expect(await repo.watchOpen(ann).first, [sooner, later]);
  });

  test(
    'AC4 BR-FU-04 done and dismissed leave the list; reopen undoes',
    () async {
      final a = await repo.create(ann, draft(12));
      final b = await repo.create(ann, draft(13));
      await repo.setStatus(a.id, FollowUpStatus.done);
      await repo.setStatus(b.id, FollowUpStatus.dismissed);
      expect(await repo.watchOpen(ann).first, isEmpty);

      await repo.reopen(a.id);
      expect((await repo.watchOpen(ann).first).single.id, a.id);
    },
  );

  test('AC5 BR-REM-04 completion links the interaction', () async {
    final f = await repo.create(ann, draft(10));
    final interaction = await DriftInteractionsRepository(db, const Clock())
        .create(
          ann,
          InteractionDraft(
            medium: Medium.call,
            occurredAt: DateTime.utc(2027, 3, 10),
          ),
        );
    await repo.setStatus(
      f.id,
      FollowUpStatus.done,
      completedBy: interaction.id,
    );
    final row = await (db.select(
      db.followUps,
    )..where((x) => x.id.equals(f.id))).getSingle();
    expect(
      (row.status, row.completedByInteractionId),
      ('done', interaction.id),
    );

    await repo.reopen(f.id);
    final reopened = await (db.select(
      db.followUps,
    )..where((x) => x.id.equals(f.id))).getSingle();
    expect(reopened.completedByInteractionId, isNull);
  });

  test('update changes day, topics and notify', () async {
    final f = await repo.create(ann, draft(12));
    await repo.update(f.id, draft(15, topics: 'Gift idea'));
    final updated = (await repo.watchOpen(ann).first).single;
    expect(
      (updated.dueDate, updated.topics, updated.notify),
      (DateTime.utc(2027, 3, 15), 'Gift idea', true),
    );
  });

  test(
    'AC8 active follow-ups exclude archived / deleted people and react',
    () async {
      await repo.create(ann, draft(12));
      await repo.create(bob, draft(13));
      final counts = repo.watchOpenActive().map((l) => l.length);
      final done = expectLater(counts, emitsInOrder([2, 1, 0]));
      await Future<void>.delayed(Duration.zero);
      await people.setArchived(ann, archived: true);
      await Future<void>.delayed(Duration.zero);
      await people.delete(bob);
      await done;
    },
  );

  test(
    'F-016 AC5 stores time and origin; update changes time, keeps origin',
    () async {
      final f = await repo.create(
        ann,
        draft(16).copyWith(
          dueTime: const DayTime(19, 0),
          origin: FollowUpOrigin.weeklyPlan,
        ),
      );
      final row = await (db.select(
        db.followUps,
      )..where((t) => t.id.equals(f.id))).getSingle();
      expect(row.dueTime, '19:00');
      expect(row.origin, 'weekly_plan');
      expect(f.dueTime, const DayTime(19, 0));
      expect(f.origin, FollowUpOrigin.weeklyPlan);

      await repo.update(f.id, draft(17));
      final after = (await repo.watchOpen(ann).first).single;
      expect(after.dueTime, isNull);
      expect(after.origin, FollowUpOrigin.weeklyPlan);
    },
  );
}
