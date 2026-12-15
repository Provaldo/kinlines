import 'package:kinlines/core/database/database_providers.dart';
import 'package:kinlines/core/utils/clock_provider.dart';
import 'package:kinlines/features/circles/presentation/circles_controller.dart';
import 'package:kinlines/features/dates/domain/date_rules.dart';
import 'package:kinlines/features/goals/data/drift_goals_repository.dart';
import 'package:kinlines/features/goals/domain/goal.dart';
import 'package:kinlines/features/goals/domain/goal_rules.dart';
import 'package:kinlines/features/goals/domain/goals_repository.dart';
import 'package:kinlines/features/interactions/presentation/interactions_controller.dart';
import 'package:kinlines/features/people/data/people_providers.dart';
import 'package:kinlines/features/people/domain/person.dart';
import 'package:kinlines/features/usage/domain/usage.dart';
import 'package:kinlines/features/usage/presentation/usage_controller.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'goals_controller.g.dart';

@Riverpod(keepAlive: true)
GoalsRepository goalsRepository(Ref ref) => DriftGoalsRepository(
  ref.watch(appDatabaseProvider),
  ref.watch(clockProvider),
);

/// circle id → goal.
@Riverpod(keepAlive: true)
Stream<Map<String, CommunicationGoal>> circleGoals(Ref ref) =>
    ref.watch(goalsRepositoryProvider).watchCircleGoals();

/// person id → override.
@Riverpod(keepAlive: true)
Stream<Map<String, CommunicationGoal>> personGoals(Ref ref) =>
    ref.watch(goalsRepositoryProvider).watchPersonGoals();

/// Where a person's effective goal comes from (BR-GOAL-02).
enum GoalSource { circle, custom, none }

/// A person's goal and status (F-008).
typedef PersonGoalStatus = ({
  CommunicationGoal? goal,
  GoalSource source,
  ContactStatus status,

  /// Their circle is paused (F-020, BR-CIRCLE-09): no goal status.
  bool paused,
});

/// BR-GOAL-02/03/04 for one person on [today].
PersonGoalStatus goalStatusOf({
  required Person person,
  required Map<String, CommunicationGoal> circleGoals,
  required Map<String, CommunicationGoal> personGoals,
  required DateTime? lastContacted,
  required DateTime today,
  CircleStates circles = (off: const {}, paused: const {}),
}) {
  // BR-CIRCLE-09: a paused circle pauses its people's own goals too.
  if (circles.paused.contains(person.circleId)) {
    return (
      goal: null,
      source: GoalSource.none,
      status: const ContactStatus.noGoal(),
      paused: true,
    );
  }
  final override = personGoals[person.id];
  final goal = effectiveGoal(
    person: override,
    // BR-CIRCLE-08: an off circle's goal doesn't apply.
    circle: circles.off.contains(person.circleId)
        ? null
        : circleGoals[person.circleId],
  );
  final source = override != null
      ? (override.enabled ? GoalSource.custom : GoalSource.none)
      : (goal == null ? GoalSource.none : GoalSource.circle);
  return (
    goal: goal,
    source: source,
    status: person.isArchived
        ? const ContactStatus.noGoal()
        : contactStatus(
            goal: goal,
            lastContactDay: lastContacted == null
                ? null
                : calendarDay(lastContacted.toLocal()),
            addedDay: calendarDay(person.createdAt.toLocal()),
            today: today,
          ),
    paused: false,
  );
}

/// person id → goal and status, for every active person (BR-GOAL-06).
@riverpod
Stream<Map<String, PersonGoalStatus>> goalStatuses(Ref ref) async* {
  // Every watch before the first await (see summaryCounts).
  final today = ref.watch(todayProvider);
  final circlesF = ref.watch(circleGoalsProvider.future);
  final overridesF = ref.watch(personGoalsProvider.future);
  final lastF = ref.watch(lastContactedMapProvider.future);
  final statesF = ref.watch(circleStatesProvider.future);
  final repo = ref.watch(peopleRepositoryProvider);
  final circles = await circlesF;
  final overrides = await overridesF;
  final last = await lastF;
  final states = await statesF;
  yield* repo.watchPeople().map(
    (people) => {
      for (final p in people)
        p.id: goalStatusOf(
          person: p,
          circleGoals: circles,
          personGoals: overrides,
          lastContacted: last[p.id],
          today: today,
          circles: states,
        ),
    },
  );
}

/// Goal edits (F-008).
@Riverpod(keepAlive: true)
class GoalsController extends _$GoalsController {
  @override
  void build() {}

  Future<void> setCircleGoal(String circleId, CommunicationGoal goal) {
    ref.countUsage(UsageKey.settingContactGoals);
    return ref.read(goalsRepositoryProvider).setCircleGoal(circleId, goal);
  }

  /// `null` = follow the circle.
  Future<void> setPersonGoal(String personId, CommunicationGoal? goal) {
    ref.countUsage(UsageKey.personGoalSet);
    return ref.read(goalsRepositoryProvider).setPersonGoal(personId, goal);
  }
}
