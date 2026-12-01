import 'package:circles/core/database/database_providers.dart';
import 'package:circles/core/l10n/l10n.dart';
import 'package:circles/core/notifications/notification_service.dart';
import 'package:circles/core/utils/clock_provider.dart';
import 'package:circles/features/circles/data/circles_providers.dart';
import 'package:circles/features/dates/domain/date_rules.dart';
import 'package:circles/features/dates/domain/important_date.dart';
import 'package:circles/features/dates/domain/reminder_offset.dart';
import 'package:circles/features/dates/presentation/dates_controller.dart';
import 'package:circles/features/follow_ups/domain/follow_up.dart';
import 'package:circles/features/follow_ups/presentation/follow_ups_controller.dart';
import 'package:circles/features/goals/presentation/goals_controller.dart';
import 'package:circles/features/interactions/presentation/interactions_controller.dart';
import 'package:circles/features/people/data/people_providers.dart';
import 'package:circles/features/people/domain/person.dart';
import 'package:circles/features/reach_out/domain/reach_out.dart';
import 'package:circles/features/reminders/data/drift_settings_repository.dart';
import 'package:circles/features/reminders/domain/reminder_rules.dart';
import 'package:circles/features/reminders/domain/reminders.dart';
import 'package:circles/features/reminders/domain/settings_repository.dart';
import 'package:circles/features/settings/presentation/language_controller.dart';
import 'package:circles/features/weekly_plan/presentation/weekly_plan_controller.dart';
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

/// The notification texts (BR-REM-03: display name + event type only).
ScheduledNotification toNotification(PlannedReminder r, AppLocalizations l10n) {
  final title = switch (r.subject) {
    FollowUpReminder() => l10n.notif_followUp(r.personLabel),
    ReachOutSummary(:final count) => l10n.notif_reachOut(count),
    WeeklyPlanReminder() => l10n.notif_weeklyPlan,
    DateReminder(:final kind, :final offset, :final daysUntil, :final label) =>
      () {
        final when = whenPhrase(offset, daysUntil, l10n);
        return switch (kind) {
          DateKind.birthday => l10n.notif_birthday(r.personLabel, when),
          DateKind.anniversary => l10n.notif_anniversary(r.personLabel, when),
          DateKind.nameDay => l10n.notif_nameDay(r.personLabel, when),
          DateKind.custom => l10n.notif_custom(
            r.personLabel,
            label ?? l10n.dateKind_custom,
            when,
          ),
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
  final settings = await ref.watch(reminderSettingsProvider.future);
  final dates = await ref.watch(activeDatesForRemindersProvider.future);
  final followUps = await ref.watch(activeFollowUpsForRemindersProvider.future);
  final rules = await ref.watch(circleRulesProvider.future);
  final summary = await ref.watch(summaryCountsProvider.future);
  final weeklyPlan = await ref.watch(weeklyPlanSettingsProvider.future);

  final planned = remindersFor(
    dates: dates,
    followUps: followUps,
    circleRules: rules,
    settings: settings,
    now: ref.read(clockProvider).now(),
    summary: summary,
    weeklyPlan: weeklyPlan,
  );
  final language = await ref.watch(languageSettingProvider.future);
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
  final today = ref.watch(todayProvider);
  final circleGoals = await ref.watch(circleGoalsProvider.future);
  final personGoals = await ref.watch(personGoalsProvider.future);
  final last = await ref.watch(lastContactedForRemindersProvider.future);
  yield* ref.watch(peopleRepositoryProvider).watchPeople().map((people) {
    final goals = [
      for (final p in people)
        if (goalStatusOf(
              person: p,
              circleGoals: circleGoals,
              personGoals: personGoals,
              lastContacted: last[p.id],
              today: today,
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

  Future<void> save(ReminderSettings s) =>
      ref.read(settingsRepositoryProvider).saveReminderSettings(s);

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
