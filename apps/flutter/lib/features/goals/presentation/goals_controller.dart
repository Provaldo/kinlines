import 'package:circles/core/database/database_providers.dart';
import 'package:circles/core/utils/clock_provider.dart';
import 'package:circles/features/dates/domain/date_rules.dart';
import 'package:circles/features/goals/data/drift_goals_repository.dart';
import 'package:circles/features/goals/domain/goal.dart';
import 'package:circles/features/goals/domain/goal_rules.dart';
import 'package:circles/features/goals/domain/goals_repository.dart';
import 'package:circles/features/interactions/presentation/interactions_controller.dart';
import 'package:circles/features/people/data/people_providers.dart';
import 'package:circles/features/people/domain/person.dart';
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
});

/// BR-GOAL-02/03/04 for one person on [today].
PersonGoalStatus goalStatusOf({
  required Person person,
  required Map<String, CommunicationGoal> circleGoals,
  required Map<String, CommunicationGoal> personGoals,
  required DateTime? lastContacted,
  required DateTime today,
}) {
  final override = personGoals[person.id];
  final goal = effectiveGoal(
    person: override,
    circle: circleGoals[person.circleId],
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
  );
}

/// person id → goal and status, for every active person (BR-GOAL-06).
@riverpod
Stream<Map<String, PersonGoalStatus>> goalStatuses(Ref ref) async* {
  final today = ref.watch(todayProvider);
  final circles = await ref.watch(circleGoalsProvider.future);
  final overrides = await ref.watch(personGoalsProvider.future);
  final last = await ref.watch(lastContactedMapProvider.future);
  yield* ref
      .watch(peopleRepositoryProvider)
      .watchPeople()
      .map(
        (people) => {
          for (final p in people)
            p.id: goalStatusOf(
              person: p,
              circleGoals: circles,
              personGoals: overrides,
              lastContacted: last[p.id],
              today: today,
            ),
        },
      );
}

/// Goal edits (F-008).
@Riverpod(keepAlive: true)
class GoalsController extends _$GoalsController {
  @override
  void build() {}

  Future<void> setCircleGoal(String circleId, CommunicationGoal goal) =>
      ref.read(goalsRepositoryProvider).setCircleGoal(circleId, goal);

  /// `null` = follow the circle.
  Future<void> setPersonGoal(String personId, CommunicationGoal? goal) =>
      ref.read(goalsRepositoryProvider).setPersonGoal(personId, goal);
}
