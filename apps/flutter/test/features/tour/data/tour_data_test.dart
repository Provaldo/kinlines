import 'package:clock/clock.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/core/database/app_database.dart';
import 'package:kinlines/core/utils/clock_provider.dart';
import 'package:kinlines/features/circles/data/circles_providers.dart';
import 'package:kinlines/features/dates/presentation/dates_controller.dart';
import 'package:kinlines/features/facts/presentation/facts_controller.dart';
import 'package:kinlines/features/follow_ups/presentation/follow_ups_controller.dart';
import 'package:kinlines/features/goals/presentation/goals_controller.dart';
import 'package:kinlines/features/interactions/presentation/interactions_controller.dart';
import 'package:kinlines/features/people/data/people_providers.dart';
import 'package:kinlines/features/tour/data/drift_tour_repository.dart';
import 'package:kinlines/features/tour/data/tour_providers.dart';
import 'package:kinlines/features/tour/data/tour_sample.dart';
import 'package:kinlines/features/tour/domain/tour_parts.dart';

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
  group('BR-TOUR-01 tour_seen', () {
    late AppDatabase db;
    late DriftTourRepository repo;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      repo = DriftTourRepository(db);
    });
    tearDown(() => db.close());

    Future<void> setRaw(String key, String value) => db
        .into(db.appSettings)
        .insertOnConflictUpdate(
          AppSettingsCompanion.insert(key: key, value: value),
        );

    test('nothing seen on a fresh install; parts add up', () async {
      expect(await repo.seen(), isEmpty);
      await repo.markSeen(introParts);
      await repo.markSeen([TourPart.people]);
      await repo.markSeen([TourPart.people]);
      expect(await repo.seen(), {
        TourPart.welcome,
        TourPart.map,
        TourPart.people,
      });
    });

    test('AC11: a finished v1 tour counts as all seen', () async {
      await setRaw(DriftTourRepository.legacyCompletedKey, 'true');
      expect(await repo.seen(), TourPart.values.toSet());
    });

    test(
      'delete all data starts it again (fresh install, BR-DATA-02)',
      () async {
        await repo.markSeen(wholeTour);
        await setRaw(DriftTourRepository.legacyCompletedKey, 'true');
        await db.resetToFreshInstall();
        expect(await repo.seen(), isEmpty);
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
