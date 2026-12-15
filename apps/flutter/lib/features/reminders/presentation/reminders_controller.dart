import 'package:kinlines/core/database/database_providers.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/core/notifications/notification_service.dart';
import 'package:kinlines/core/utils/clock_provider.dart';
import 'package:kinlines/features/circles/data/circles_providers.dart';
import 'package:kinlines/features/circles/presentation/circles_controller.dart';
import 'package:kinlines/features/dates/domain/date_rules.dart';
import 'package:kinlines/features/dates/domain/important_date.dart';
import 'package:kinlines/features/dates/domain/reminder_offset.dart';
import 'package:kinlines/features/dates/presentation/dates_controller.dart';
import 'package:kinlines/features/follow_ups/domain/follow_up.dart';
import 'package:kinlines/features/follow_ups/presentation/follow_ups_controller.dart';
import 'package:kinlines/features/goals/presentation/goals_controller.dart';
import 'package:kinlines/features/interactions/presentation/interactions_controller.dart';
import 'package:kinlines/features/people/data/people_providers.dart';
import 'package:kinlines/features/people/domain/person.dart';
import 'package:kinlines/features/reach_out/domain/reach_out.dart';
import 'package:kinlines/features/reminders/data/drift_settings_repository.dart';
import 'package:kinlines/features/reminders/domain/reminder_rules.dart';
import 'package:kinlines/features/reminders/domain/reminders.dart';
import 'package:kinlines/features/reminders/domain/settings_repository.dart';
import 'package:kinlines/features/settings/presentation/language_controller.dart';
import 'package:kinlines/features/usage/domain/usage.dart';
import 'package:kinlines/features/usage/presentation/usage_controller.dart';
import 'package:kinlines/features/weekly_plan/presentation/weekly_plan_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'reminders_controller.g.dart';

/// Overridden in `bootstrap()` with the initialized platform service, and in
/// tests with a fake.
@Riverpod(keepAlive: true)
NotificationService notificationService(Ref ref) =>
    throw UnimplementedError('notificationServiceProvider must be overridden');

@Riverpod(keepAlive: true)
SettingsRepository settingsRepository(Ref ref) =>
    DriftSettingsRepository(ref.watch(appDatabaseProvider));

@Riverpod(keepAlive: true)
Stream<ReminderSettings> reminderSettings(Ref ref) =>
    ref.watch(settingsRepositoryProvider).watchReminderSettings();

/// Payload of the daily summary: opens the Reach out tab (F-009 AC8).
const reachOutPayload = 'reach-out';

/// Payload of the weekly planning reminder: opens the planning flow (F-016).
const weeklyPlanPayload = 'weekly-plan';

/// The notification texts (BR-REM-03: the event type only, never a name:
/// Samsung shows the text on the lock screen despite `private`).
ScheduledNotification toNotification(PlannedReminder r, AppLocalizations l10n) {
  final title = switch (r.subject) {
    FollowUpReminder() => l10n.notif_followUp,
    ReachOutSummary(:final count) => l10n.notif_reachOut(count),
    WeeklyPlanReminder() => l10n.notif_weeklyPlan,
    DateReminder(:final kind, :final offset, :final daysUntil) => () {
      final when = whenPhrase(offset, daysUntil, l10n);
      return switch (kind) {
        DateKind.birthday => l10n.notif_birthday(when),
        DateKind.anniversary => l10n.notif_anniversary(when),
        DateKind.nameDay => l10n.notif_nameDay(when),
        DateKind.custom => l10n.notif_custom(when),
      };
    }(),
  };
  return ScheduledNotification(
    id: r.id,
    when: r.when,
    title: title,
    payload: switch (r.subject) {
      ReachOutSummary() => reachOutPayload,
      WeeklyPlanReminder() => weeklyPlanPayload,
      _ => r.personId,
    },
  );
}

/// "today", "tomorrow", "in 3 days", "in 1 week", "in 2 months".
String whenPhrase(ReminderOffset offset, int daysUntil, AppLocalizations l10n) {
  if (daysUntil <= 0) return l10n.when_today;
  if (daysUntil == 1) return l10n.when_tomorrow;
  if (offset.unit == ReminderUnit.month && offset.n > 0) {
    return l10n.when_inMonths(offset.n);
  }
  if (daysUntil % 7 == 0) return l10n.when_inWeeks(daysUntil ~/ 7);
  return l10n.when_inDays(daysUntil);
}

/// The app language for texts built outside the widget tree: [picked] (the
/// Settings choice, ADR-0014), else the phone's if supported, else English.
Locale appLocale([String? picked]) {
  final locale = picked == null
      ? WidgetsBinding.instance.platformDispatcher.locale
      : Locale(picked);
  final supported = AppLocalizations.supportedLocales.any(
    (l) => l.languageCode == locale.languageCode,
  );
  return supported ? Locale(locale.languageCode) : const Locale('en');
}

/// Reconciles scheduled notifications with the data (BR-REM-05): recomputes
/// on any change to dates, follow-ups, people, circle rules or settings, and
/// at local midnight. Returns how many were scheduled.
@Riverpod(keepAlive: true)
Future<int> reminderSync(Ref ref) async {
  ref.watch(todayProvider); // midnight re-sync
  // Every watch before the first await (see summaryCounts).
  final settingsF = ref.watch(reminderSettingsProvider.future);
  final datesF = ref.watch(activeDatesForRemindersProvider.future);
  final followUpsF = ref.watch(activeFollowUpsForRemindersProvider.future);
  final rulesF = ref.watch(circleRulesProvider.future);
  final summaryF = ref.watch(summaryCountsProvider.future);
  final weeklyPlanF = ref.watch(weeklyPlanSettingsProvider.future);
  final statesF = ref.watch(circleStatesProvider.future);
  final languageF = ref.watch(languageSettingProvider.future);
  final settings = await settingsF;
  final dates = await datesF;
  final followUps = await followUpsF;
  final rules = await rulesF;
  final summary = await summaryF;
  final weeklyPlan = await weeklyPlanF;
  // BR-CIRCLE-09: no notifications for people in a paused circle.
  final paused = (await statesF).paused;

  final planned = remindersFor(
    dates: [
      for (final d in dates)
        if (!paused.contains(d.$2.circleId)) d,
    ],
    followUps: [
      for (final f in followUps)
        if (!paused.contains(f.$2.circleId)) f,
    ],
    circleRules: rules,
    settings: settings,
    now: ref.read(clockProvider).now(),
    summary: summary,
    weeklyPlan: weeklyPlan,
  );
  final language = await languageF;
  final l10n = lookupAppLocalizations(appLocale(language));
  await ref.read(notificationServiceProvider).replaceAll([
    for (final r in planned) toNotification(r, l10n),
  ]);
  return planned.length;
}

@Riverpod(keepAlive: true)
Stream<List<(ImportantDate, Person)>> activeDatesForReminders(Ref ref) =>
    ref.watch(datesRepositoryProvider).watchActiveDates();

@Riverpod(keepAlive: true)
Stream<List<(FollowUp, Person)>> activeFollowUpsForReminders(Ref ref) =>
    ref.watch(followUpsRepositoryProvider).watchOpenActive();

/// BR-REM-07: people Overdue or Due today on each of the next 7 days.
@Riverpod(keepAlive: true)
Stream<Map<DateTime, int>> summaryCounts(Ref ref) async* {
  // Every watch before the first await: a dependency changing mid-way
  // disposes this ref (Riverpod), so nothing may be watched after an await.
  final today = ref.watch(todayProvider);
  final circleGoalsF = ref.watch(circleGoalsProvider.future);
  final personGoalsF = ref.watch(personGoalsProvider.future);
  final lastF = ref.watch(lastContactedForRemindersProvider.future);
  final statesF = ref.watch(circleStatesProvider.future);
  final people = ref.watch(peopleRepositoryProvider);
  final circleGoals = await circleGoalsF;
  final personGoals = await personGoalsF;
  final last = await lastF;
  final states = await statesF;
  yield* people.watchPeople().map((people) {
    final goals = [
      for (final p in people)
        if (goalStatusOf(
              person: p,
              circleGoals: circleGoals,
              personGoals: personGoals,
              lastContacted: last[p.id],
              today: today,
              circles: states,
            ).goal
            case final goal?)
          (
            goal: goal,
            startDay: calendarDay((last[p.id] ?? p.createdAt).toLocal()),
          ),
    ];
    return summaryCountsFor(goals: goals, today: today);
  });
}

/// person id → last contact (kept alive for the sync).
@Riverpod(keepAlive: true)
Stream<Map<String, DateTime>> lastContactedForReminders(Ref ref) =>
    ref.watch(interactionsRepositoryProvider).watchLastContacted();

/// circle id → reminder rules (BR-REM-06).
@Riverpod(keepAlive: true)
Stream<Map<String, ReminderRules>> circleRules(Ref ref) => ref
    .watch(circlesRepositoryProvider)
    .watchCircles()
    .map((list) => {for (final c in list) c.circle.id: c.circle.reminderRules});

/// Person ids to open from notifications: the one that launched the app,
/// then every tap while it runs (AC6).
@Riverpod(keepAlive: true)
Stream<NotificationOpen> notificationOpens(Ref ref) async* {
  final service = ref.watch(notificationServiceProvider);
  final launch = await service.launchPayload();
  if (launch != null) yield NotificationOpen(launch);
  yield* service.taps.map(NotificationOpen.new);
}

/// One open request. Identity equality on purpose: tapping two reminders of
/// the same person must navigate twice.
class NotificationOpen {
  new(this.personId);

  final String personId;
}

/// Settings and permission actions (F-007).
@Riverpod(keepAlive: true)
class RemindersController extends _$RemindersController {
  @override
  void build() {}

  Future<ReminderSettings> _current() =>
      ref.read(reminderSettingsProvider.future);

  Future<void> save(ReminderSettings s) {
    ref.countUsage(UsageKey.settingReminders);
    return ref.read(settingsRepositoryProvider).saveReminderSettings(s);
  }

  Future<void> setEnabled({required bool enabled}) async {
    await save((await _current()).copyWith(enabled: enabled));
    // Turning reminders on (again) asks for the permission directly (AC7).
    if (enabled) {
      await ref.read(notificationServiceProvider).requestPermission();
    }
  }

  Future<void> setTime(int hour, int minute) async =>
      await save((await _current()).copyWith(hour: hour, minute: minute));

  /// Whether the in-context explainer should be shown now (AC7).
  Future<bool> shouldExplainPermission() async {
    final s = await _current();
    if (!s.enabled || s.permissionAsked) return false;
    return !await ref.read(notificationServiceProvider).isPermitted();
  }

  Future<void> answerExplainer({required bool allow}) async {
    await save((await _current()).copyWith(permissionAsked: true));
    if (allow) await ref.read(notificationServiceProvider).requestPermission();
  }
}
