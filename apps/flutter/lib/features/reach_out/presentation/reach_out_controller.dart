import 'package:circles/core/utils/clock_provider.dart';
import 'package:circles/features/goals/presentation/goals_controller.dart';
import 'package:circles/features/people/data/people_providers.dart';
import 'package:circles/features/reach_out/domain/reach_out.dart';
import 'package:circles/features/reminders/presentation/reminders_controller.dart';
import 'package:circles/features/weekly_plan/presentation/weekly_plan_controller.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'reach_out_controller.g.dart';

/// The Reach out list for today (F-009, BR-REACH-01/02).
@riverpod
Stream<List<ReachOutEntry>> reachOutEntries(Ref ref) async* {
  final today = ref.watch(todayProvider);
  final statuses = await ref.watch(goalStatusesProvider.future);
  final dates = await ref.watch(activeDatesForRemindersProvider.future);
  final followUps = await ref.watch(activeFollowUpsForRemindersProvider.future);
  final planned = await ref.watch(thisWeekPlannedProvider.future);
  yield* ref
      .watch(peopleRepositoryProvider)
      .watchPeople()
      .map(
        (people) => reachOut(
          people: people,
          statuses: {
            for (final MapEntry(:key, :value) in statuses.entries)
              key: (value.goal, value.status),
          },
          dates: dates,
          followUps: followUps,
          today: today,
          planned: planned,
        ),
      );
}

/// Whether any circle has an active goal (empty-state hint, F-009 AC6).
@riverpod
Future<bool> anyCircleGoal(Ref ref) async =>
    (await ref.watch(circleGoalsProvider.future)).values.any((g) => g.enabled);
