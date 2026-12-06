import 'package:circles/core/platform/platform_providers.dart';
import 'package:circles/features/app_lock/data/lock_providers.dart';
import 'package:circles/features/backup/data/backup_providers.dart';
import 'package:circles/features/circles/data/circles_providers.dart';
import 'package:circles/features/contact_exchange/presentation/my_cards_controller.dart';
import 'package:circles/features/contact_methods/presentation/contact_methods_controller.dart';
import 'package:circles/features/dates/presentation/dates_controller.dart';
import 'package:circles/features/facts/presentation/facts_controller.dart';
import 'package:circles/features/follow_ups/presentation/follow_ups_controller.dart';
import 'package:circles/features/gift_ideas/presentation/gift_ideas_controller.dart';
import 'package:circles/features/goals/presentation/goals_controller.dart';
import 'package:circles/features/important_people/presentation/links_controller.dart';
import 'package:circles/features/interactions/presentation/interactions_controller.dart';
import 'package:circles/features/people/data/people_providers.dart';
import 'package:circles/features/reminders/presentation/reminders_controller.dart';
import 'package:circles/features/tour/data/tour_providers.dart';
import 'package:circles/features/tour/domain/tour_parts.dart';
import 'package:circles/features/tour/domain/tour_repository.dart';
import 'package:circles/features/usage/data/usage_providers.dart';
import 'package:circles/features/weekly_plan/domain/weekly_plan.dart';

import 'fake_app_lock.dart';
import 'fake_backup_service.dart';
import 'fake_circles_repository.dart';
import 'fake_contact_methods_repository.dart';
import 'fake_dates_repository.dart';
import 'fake_facts_repository.dart';
import 'fake_follow_ups_repository.dart';
import 'fake_gift_ideas_repository.dart';
import 'fake_goals_repository.dart';
import 'fake_interactions_repository.dart';
import 'fake_links_repository.dart';
import 'fake_my_cards_repository.dart';
import 'fake_people_repository.dart';
import 'fake_settings_repository.dart';
import 'fake_usage_repository.dart';

class FakeTourRepository implements TourRepository {
  /// [completed]: every part seen (a finished v1 tour), the default so other
  /// feature tests never see a tour. Or [seenParts].
  new({bool completed = true, Set<TourPart>? seenParts})
    : seenParts = seenParts ?? (completed ? TourPart.values.toSet() : {});

  Set<TourPart> seenParts;

  /// Each `markSeen` call's parts.
  final marked = <Set<TourPart>>[];

  int get marks => marked.length;

  @override
  Future<Set<TourPart>> seen() async => {...seenParts};

  @override
  Future<void> markSeen(Iterable<TourPart> parts) async {
    marked.add(parts.toSet());
    seenParts = {...seenParts, ...parts};
  }
}

/// The tour sandbox on fresh fakes (widget tests can't run drift, see
/// testing-howto.md). [sandboxes] collects each tour's people, so tests can
/// check what the tour wrote and that the real repositories stayed untouched.
class FakeTourData {
  final sandboxes = <FakePeopleRepository>[];
  int closed = 0;

  /// What the sandbox pages counted (F-017; never the user's store).
  final sandboxUsage = FakeUsageRepository();

  Future<TourData> call() async {
    final people = FakePeopleRepository();
    sandboxes.add(people);
    return TourData([
      circlesRepositoryProvider.overrideWithValue(FakeCirclesRepository()),
      peopleRepositoryProvider.overrideWithValue(people),
      factsRepositoryProvider.overrideWithValue(FakeFactsRepository()),
      giftIdeasRepositoryProvider.overrideWithValue(FakeGiftIdeasRepository()),
      linksRepositoryProvider.overrideWithValue(FakeLinksRepository(people)),
      datesRepositoryProvider.overrideWithValue(FakeDatesRepository(people)),
      interactionsRepositoryProvider.overrideWithValue(
        FakeInteractionsRepository(),
      ),
      followUpsRepositoryProvider.overrideWithValue(
        FakeFollowUpsRepository(people),
      ),
      goalsRepositoryProvider.overrideWithValue(FakeGoalsRepository()),
      contactMethodsRepositoryProvider.overrideWithValue(
        FakeContactMethodsRepository(),
      ),
      myCardsRepositoryProvider.overrideWithValue(FakeMyCardsRepository()),
      // A fresh install's settings: Plan your week is on.
      settingsRepositoryProvider.overrideWithValue(
        FakeSettingsRepository()..weeklyPlan = const WeeklyPlanSettings(),
      ),
      lockRepositoryProvider.overrideWithValue(FakeLockRepository()),
      backupServiceProvider.overrideWithValue(FakeBackupService()),
      deviceRegionProvider.overrideWith((ref) async => 'GR'),
      // The sandbox counts into its own store (BR-USAGE-02).
      usageRepositoryProvider.overrideWithValue(sandboxUsage),
    ], () async => closed++);
  }
}
