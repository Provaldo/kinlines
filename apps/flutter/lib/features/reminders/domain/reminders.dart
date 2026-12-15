import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:kinlines/features/dates/domain/date_rules.dart';
import 'package:kinlines/features/dates/domain/important_date.dart';
import 'package:kinlines/features/dates/domain/reminder_offset.dart';
import 'package:kinlines/features/follow_ups/domain/follow_up.dart';
import 'package:kinlines/features/people/domain/person.dart';
import 'package:kinlines/features/people/domain/person_rules.dart';
import 'package:kinlines/features/reminders/domain/reminder_rules.dart';
import 'package:kinlines/features/weekly_plan/domain/weekly_plan.dart';

part 'reminders.freezed.dart';

/// Days ahead the scheduler plans (BR-REM-05).
const reminderWindowDays = 60;

/// Max scheduled notifications (iOS allows 64 pending; BR-REM-05).
const maxScheduledReminders = 60;

/// Settings → Reminders (F-007).
@freezed
abstract class ReminderSettings with _$ReminderSettings {
  const factory({
    @Default(true) bool enabled,
    @Default(9) int hour,
    @Default(0) int minute,

    /// The permission explainer was already shown (AC7).
    @Default(false) bool permissionAsked,

    /// Daily reach-out summary (F-009, BR-REM-07).
    @Default(true) bool reachOutSummary,
  }) = _ReminderSettings;
}

/// What a reminder is about. Only the type and the person's name ever reach
/// the notification text (BR-REM-03); a custom date's own `label` too.
@freezed
sealed class ReminderSubject with _$ReminderSubject {
  const factory date({
    required DateKind kind,
    required ReminderOffset offset,

    /// Calendar days from the notification's day to the date.
    required int daysUntil,
    String? label,
  }) = DateReminder;

  const factory followUp() = FollowUpReminder;

  /// "N people to reach out to" (BR-REM-07); opens Reach out.
  const factory reachOut({required int count}) = ReachOutSummary;

  /// "Plan your week" (BR-PLAN-01); opens the planning flow.
  const factory weeklyPlan() = WeeklyPlanReminder;
}

/// One notification to schedule.
@freezed
abstract class PlannedReminder with _$PlannedReminder {
  const factory({
    /// Stable notification id (same input → same id).
    required int id,

    /// Date or follow-up id.
    required String sourceId,
    required String personId,
    required String personLabel,

    /// Local wall-clock time.
    required DateTime when,
    required ReminderSubject subject,
  }) = _PlannedReminder;
}

/// BR-REM-08: when [offset] before the date falling on [occurrence] (a
/// UTC-midnight calendar day) fires, in local wall-clock time.
DateTime reminderTime(
  ReminderOffset offset,
  DateTime occurrence,
  ReminderSettings settings,
) {
  final (y, m, d) = (occurrence.year, occurrence.month, occurrence.day);
  final n = offset.n;
  DateTime at(int year, int month, int day) =>
      DateTime(year, month, day, settings.hour, settings.minute);
  switch (offset.unit) {
    case ReminderUnit.hour:
      return DateTime(y, m, d, -n);
    case ReminderUnit.day:
      return at(y, m, d - n);
    case ReminderUnit.week:
      return at(y, m, d - 7 * n);
    case ReminderUnit.month:
      final first = DateTime(y, m - n);
      final lastDay = DateTime(first.year, first.month + 1, 0).day;
      return at(first.year, first.month, d > lastDay ? lastDay : d);
  }
}

/// BR-REM-01/02/05/06/08: every reminder in the next [reminderWindowDays] days
/// after [now] (local), nearest first, at most [maxScheduledReminders].
/// Callers pass only active people (not archived/deleted) and their open
/// follow-ups / non-deleted dates.
List<PlannedReminder> remindersFor({
  required List<(ImportantDate, Person)> dates,
  required List<(FollowUp, Person)> followUps,
  required Map<String, ReminderRules> circleRules,
  required ReminderSettings settings,
  required DateTime now,

  /// Day → people Overdue or Due today that day (BR-REM-07).
  Map<DateTime, int> summary = const {},

  /// Weekly planning (BR-PLAN-01); null = off.
  WeeklyPlanSettings? weeklyPlan,
}) {
  if (!settings.enabled) return const [];
  final today = DateTime.utc(now.year, now.month, now.day);
  final windowEnd = today.add(const Duration(days: reminderWindowDays));
  final windowEndLocal = DateTime(
    windowEnd.year,
    windowEnd.month,
    windowEnd.day,
  );
  DateTime at(DateTime day) =>
      DateTime(day.year, day.month, day.day, settings.hour, settings.minute);
  bool inWindow(DateTime when) =>
      when.isAfter(now) && when.isBefore(windowEndLocal);

  final result = <PlannedReminder>[];
  for (final (date, person) in dates) {
    for (final offset in effectiveOffsets(date, circleRules[person.circleId])) {
      // The first occurrence (from today) whose reminder is still ahead.
      DateTime? occurrence;
      DateTime? fireAt;
      var from = today;
      for (var i = 0; i < 3; i++) {
        final occ = nextOccurrence(date, from);
        if (occ == null) break;
        final fire = reminderTime(offset, occ, settings);
        if (fire.isAfter(now)) {
          occurrence = occ;
          fireAt = fire;
          break;
        }
        from = occ.add(const Duration(days: 1));
      }
      if (occurrence == null || fireAt == null || !inWindow(fireAt)) continue;
      final when = fireAt;
      final fireDay = DateTime.utc(when.year, when.month, when.day);
      result.add(
        PlannedReminder(
          id: _stableId('${date.id}:${offset.n}${offset.unit.key}'),
          sourceId: date.id,
          personId: person.id,
          personLabel: displayLabel(person),
          when: when,
          subject: ReminderSubject.date(
            kind: date.kind,
            offset: offset,
            daysUntil: occurrence.difference(fireDay).inDays,
            label: date.kind == DateKind.custom ? date.label : null,
          ),
        ),
      );
    }
  }
  for (final (f, person) in followUps) {
    // BR-REM-06: each follow-up's own Yes / No (owner 2026-12-03).
    if (!f.isOpen || !f.notify) {
      continue;
    }
    // BR-PLAN-04: a follow-up's own time, else the daily reminder time.
    final when = f.dueTime?.on(f.dueDate) ?? at(f.dueDate);
    if (!inWindow(when)) continue;
    result.add(
      PlannedReminder(
        id: _stableId('${f.id}:follow-up'),
        sourceId: f.id,
        personId: person.id,
        personLabel: displayLabel(person),
        when: when,
        subject: const ReminderSubject.followUp(),
      ),
    );
  }
  if (weeklyPlan != null) {
    for (final when in planReminderTimes(weeklyPlan, now, windowEndLocal)) {
      result.add(
        PlannedReminder(
          id: _stableId('weekly-plan:${when.toIso8601String()}'),
          sourceId: 'weekly-plan',
          personId: '',
          personLabel: '',
          when: when,
          subject: const ReminderSubject.weeklyPlan(),
        ),
      );
    }
  }
  result.sort((a, b) => a.when.compareTo(b.when));
  final kept = result.take(maxScheduledReminders).toList();

  // BR-REM-07: summaries only fill the slots left by dates and follow-ups.
  if (settings.reachOutSummary) {
    final summaries = [
      for (final MapEntry(key: day, value: count) in summary.entries)
        if (count > 0 && inWindow(at(day)))
          PlannedReminder(
            id: _stableId('reach-out:${day.toIso8601String()}'),
            sourceId: 'reach-out',
            personId: '',
            personLabel: '',
            when: at(day),
            subject: ReminderSubject.reachOut(count: count),
          ),
    ]..sort((a, b) => a.when.compareTo(b.when));
    kept
      ..addAll(summaries.take(maxScheduledReminders - kept.length))
      ..sort((a, b) => a.when.compareTo(b.when));
  }
  return kept;
}

/// FNV-1a, 31 bits: a stable, non-negative notification id.
int _stableId(String key) {
  var hash = 0x811c9dc5;
  for (final unit in key.codeUnits) {
    hash ^= unit;
    hash = (hash * 0x01000193) & 0xffffffff;
  }
  return hash & 0x7fffffff;
}
