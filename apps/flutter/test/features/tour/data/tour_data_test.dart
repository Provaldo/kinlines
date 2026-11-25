import 'package:circles/core/database/app_database.dart';
import 'package:circles/core/utils/clock_provider.dart';
import 'package:circles/features/circles/data/circles_providers.dart';
import 'package:circles/features/dates/presentation/dates_controller.dart';
import 'package:circles/features/facts/presentation/facts_controller.dart';
import 'package:circles/features/follow_ups/presentation/follow_ups_controller.dart';
import 'package:circles/features/goals/presentation/goals_controller.dart';
import 'package:circles/features/interactions/presentation/interactions_controller.dart';
import 'package:circles/features/people/data/people_providers.dart';
import 'package:circles/features/tour/data/drift_tour_repository.dart';
import 'package:circles/features/tour/data/tour_providers.dart';
import 'package:circles/features/tour/data/tour_sample.dart';
import 'package:clock/clock.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _texts = TourSampleTexts(
  annaFirstName: 'Anna',
  annaLastName: 'Berg',
  annaLike: 'Hiking',
  annaJob: 'Architect',
  annaFollowUp: 'New job',
  mariaFirstName: 'Maria',
  mariaNickname: 'Mum',
  nikosFirstName: 'Nikos',
  leoFirstName: 'Leo',
  leoLastName: 'Martin',
  leoMetWhere: 'Meetup',
);

void main() {
  group('BR-TOUR-01 tour_completed', () {
    late AppDatabase db;
    late DriftTourRepository repo;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      repo = DriftTourRepository(db);
    });
    tearDown(() => db.close());

    test('not completed on a fresh install; completed once marked', () async {
      expect(await repo.isCompleted(), isFalse);
      await repo.markCompleted();
      await repo.markCompleted();
      expect(await repo.isCompleted(), isTrue);
    });

    test(
      'delete all data starts it again (fresh install, BR-DATA-02)',
      () async {
        await repo.markCompleted();
        await db.resetToFreshInstall();
        expect(await repo.isCompleted(), isFalse);
      },
    );
  });

  test('BR-TOUR-02 the sandbox is its own in-memory database with sample '
      'people relative to today', () async {
    final now = DateTime(2027, 3, 10, 12);
    final data = await ProviderContainer().read(tourDataProvider)();
    final sandbox = ProviderContainer(
      overrides: [
        ...data.overrides,
        clockProvider.overrideWithValue(Clock.fixed(now)),
      ],
    );
    addTearDown(() async {
      sandbox.dispose();
      await data.close();
    });

    final sample = await withClock(
      Clock.fixed(now),
      () => seedTourSample(
        TourSampleRepositories(
          circles: sandbox.read(circlesRepositoryProvider),
          people: sandbox.read(peopleRepositoryProvider),
          facts: sandbox.read(factsRepositoryProvider),
          dates: sandbox.read(datesRepositoryProvider),
          interactions: sandbox.read(interactionsRepositoryProvider),
          followUps: sandbox.read(followUpsRepositoryProvider),
        ),
        texts: _texts,
        now: now,
      ),
    );

    final people = await sandbox
        .read(peopleRepositoryProvider)
        .watchPeople()
        .first;
    expect(people.map((p) => p.firstName).toSet(), {
      'Anna',
      'Maria',
      'Nikos',
      'Leo',
    });
    final anna = people.singleWhere((p) => p.id == sample.featuredPersonId);
    final closeFriends = sample.goalCircleId;
    expect(anna.circleId, closeFriends);

    // The seeded circles came with their default goals (fresh install).
    final goals = await sandbox
        .read(goalsRepositoryProvider)
        .watchCircleGoals()
        .first;
    expect(goals[closeFriends]?.enabled, isTrue);

    // Anna's birthday is in 5 days.
    final dates = await sandbox
        .read(datesRepositoryProvider)
        .watchDates(anna.id)
        .first;
    final birthday = dates.singleWhere((d) => d.id == sample.featuredDateId);
    expect((birthday.date.month, birthday.date.day), (3, 15));

    final facts = await sandbox
        .read(factsRepositoryProvider)
        .watchFacts(anna.id)
        .first;
    expect(facts.map((f) => f.id), contains(sample.featuredFactId));
  });
}
