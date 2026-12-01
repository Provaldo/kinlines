import 'package:circles/core/utils/clock_provider.dart';
import 'package:circles/features/follow_ups/domain/follow_up.dart';
import 'package:circles/features/follow_ups/presentation/follow_ups_controller.dart';
import 'package:circles/features/goals/presentation/goals_controller.dart';
import 'package:circles/features/interactions/presentation/interactions_controller.dart';
import 'package:circles/features/people/data/people_providers.dart';
import 'package:circles/features/people/domain/person.dart';
import 'package:circles/features/reminders/presentation/reminders_controller.dart';
import 'package:circles/features/weekly_plan/domain/weekly_plan.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'weekly_plan_controller.g.dart';

/// Weekly planning settings (F-016). Kept alive for the reminder sync.
@Riverpod(keepAlive: true)
Stream<WeeklyPlanSettings> weeklyPlanSettings(Ref ref) =>
    ref.watch(settingsRepositoryProvider).watchWeeklyPlanSettings();

/// BR-PLAN-05: whether Reach out shows the "Plan your week" card.
@riverpod
Future<bool> showWeeklyPlanCard(Ref ref) async => showPlanCard(
  ref.watch(todayProvider),
  await ref.watch(weeklyPlanSettingsProvider.future),
);

/// BR-REACH-03: this week's planned items for Reach out.
@riverpod
Future<List<(FollowUp, Person)>> thisWeekPlanned(Ref ref) async =>
    thisWeekItems(
      await ref.watch(activeFollowUpsForRemindersProvider.future),
      ref.watch(todayProvider),
      await ref.watch(weeklyPlanSettingsProvider.future),
    );

/// Everything the planning screen shows, computed once per change.
typedef WeeklyPlanView = ({
  WeeklyPlanSettings settings,
  DateTime week,
  List<DateTime> days,
  List<(FollowUp, Person)> carryOver,
  Map<String, FollowUp> current,
  List<PlanSuggestion> suggestions,
  Map<String, Person> people,
});

@riverpod
Future<WeeklyPlanView> weeklyPlanView(Ref ref) async {
  final today = ref.watch(todayProvider);
  final settings = await ref.watch(weeklyPlanSettingsProvider.future);
  final followUps = await ref.watch(activeFollowUpsForRemindersProvider.future);
  final dates = await ref.watch(activeDatesForRemindersProvider.future);
  final statuses = await ref.watch(goalStatusesProvider.future);
  final last = await ref.watch(lastContactedMapProvider.future);
  final people = await ref.watch(peopleRepositoryProvider).watchPeople().first;
  return (
    settings: settings,
    week: planWeek(today, settings),
    days: planDays(today, settings),
    carryOver: carryOver(followUps, today, settings),
    current: currentPlan(followUps, today, settings),
    suggestions: planSuggestions(
      people: people,
      statuses: {
        for (final MapEntry(:key, :value) in statuses.entries)
          key: value.status,
      },
      dates: dates,
      followUps: followUps,
      lastContacted: last,
      today: today,
      settings: settings,
    ),
    people: {for (final p in people) p.id: p},
  );
}

/// "Who you connected with last week" (BR-PLAN-03): person ids.
@riverpod
Stream<Set<String>> contactedLastWeek(Ref ref) async* {
  final today = ref.watch(todayProvider);
  final settings = await ref.watch(weeklyPlanSettingsProvider.future);
  final (from, to) = lastWeekRange(today, settings);
  DateTime local(DateTime day) => DateTime(day.year, day.month, day.day);
  yield* ref
      .watch(interactionsRepositoryProvider)
      .watchContactedBetween(local(from), local(to));
}

/// Planning actions (F-016).
@Riverpod(keepAlive: true)
class WeeklyPlanController extends _$WeeklyPlanController {
  @override
  void build() {}

  Future<WeeklyPlanSettings> _settings() =>
      ref.read(weeklyPlanSettingsProvider.future);

  Future<void> saveSettings(WeeklyPlanSettings s) =>
      ref.read(settingsRepositoryProvider).saveWeeklyPlanSettings(s);

  /// BR-PLAN-03: applies the plan for the current plan week. [moved] are
  /// older planned items now part of [chosen] (they are updated, not
  /// re-created); [letGo] are dismissed.
  Future<void> save({
    required Map<String, FollowUp> current,
    required List<PlanChoice> chosen,
    Map<String, FollowUp> moved = const {},
    Set<String> letGo = const {},
  }) async {
    final repo = ref.read(followUpsRepositoryProvider);
    final changes = diffPlan({...moved, ...current}, chosen);
    for (final (personId, draft) in changes.create) {
      await repo.create(personId, draft);
    }
    for (final (id, draft) in changes.update) {
      await repo.update(id, draft);
    }
    // A moved item whose person already had a plan this week is folded in.
    final dismiss = {
      ...changes.dismiss,
      ...letGo,
      for (final MapEntry(key: personId, value: f) in moved.entries)
        if (current.containsKey(personId)) f.id,
    };
    for (final id in dismiss) {
      await repo.setStatus(id, FollowUpStatus.dismissed);
    }
    final s = await _settings();
    await saveSettings(
      s.copyWith(lastSavedWeek: planWeek(ref.read(todayProvider), s)),
    );
  }

  /// BR-PLAN-05: hide the card until the next plan week.
  Future<void> dismissCard() async {
    final s = await _settings();
    await saveSettings(
      s.copyWith(cardDismissedWeek: planWeek(ref.read(todayProvider), s)),
    );
  }
}
