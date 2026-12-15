import 'package:clock/clock.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/core/database/app_database.dart';
import 'package:kinlines/features/circles/data/drift_circles_repository.dart';
import 'package:kinlines/features/goals/data/drift_goals_repository.dart';
import 'package:kinlines/features/goals/domain/goal.dart';
import 'package:kinlines/features/interactions/domain/interaction.dart';
import 'package:kinlines/features/people/data/drift_people_repository.dart';
import 'package:kinlines/features/people/domain/person.dart';

void main() {
  late AppDatabase db;
  late DriftGoalsRepository repo;
  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = DriftGoalsRepository(db, const Clock());
  });
  tearDown(() => db.close());

  Future<Map<String, String>> circleIdsByKey() async => {
    for (final c in await DriftCirclesRepository(
      db,
      const Clock(),
    ).watchCircles().first)
      c.circle.defaultKey!.key: c.circle.id,
  };

  test(
    'AC1 BR-GOAL-07 a fresh database has the default circle goals',
    () async {
      final ids = await circleIdsByKey();
      final goals = await repo.watchCircleGoals().first;
      const weekly = CommunicationGoal(count: 1, period: CadencePeriod.week);
      expect(goals[ids['close_friends']], weekly);
      expect(goals[ids['flirts']], weekly);
      expect(goals.containsKey(ids['family']), isFalse);
      expect(goals.containsKey(ids['romantic']), isFalse);
      expect(
        goals[ids['friends']],
        const CommunicationGoal(count: 2, period: CadencePeriod.month),
      );
      expect(
        goals[ids['business']],
        const CommunicationGoal(count: 1, period: CadencePeriod.quarter),
      );
      expect(goals.containsKey(ids['acquaintances']), isFalse);
    },
  );

  test(
    'AC2 a circle goal is saved (count, period, media, off) and emitted',
    () async {
      final ids = await circleIdsByKey();
      final acq = ids['acquaintances']!;
      const goal = CommunicationGoal(
        count: 3,
        period: CadencePeriod.year,
        preferredMedia: [Medium.email, Medium.call],
      );
      await repo.setCircleGoal(acq, goal);
      expect((await repo.watchCircleGoals().first)[acq], goal);

      await repo.setCircleGoal(acq, goal.copyWith(enabled: false));
      expect((await repo.watchCircleGoals().first)[acq]!.enabled, isFalse);
    },
  );

  test('AC6 person override: custom, No goal, back to the circle', () async {
    final circle = (await circleIdsByKey())['friends']!;
    final ann = (await DriftPeopleRepository(
      db,
      const Clock(),
    ).create(PersonDraft(firstName: 'Ann', circleId: circle))).id;

    const custom = CommunicationGoal(count: 2, period: CadencePeriod.week);
    await repo.setPersonGoal(ann, custom);
    expect((await repo.watchPersonGoals().first)[ann], custom);

    await repo.setPersonGoal(ann, custom.copyWith(enabled: false));
    expect((await repo.watchPersonGoals().first)[ann]!.enabled, isFalse);

    await repo.setPersonGoal(ann, null);
    expect((await repo.watchPersonGoals().first).containsKey(ann), isFalse);
    expect(
      await db.select(db.communicationGoals).get(),
      hasLength(4), // 3 default circle goals + Ann's
      reason: 'only the 6 default circle goals remain',
    );
  });
}
