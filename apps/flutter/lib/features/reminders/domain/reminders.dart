import 'package:circles/features/dates/domain/date_rules.dart';
import 'package:circles/features/dates/domain/important_date.dart';
import 'package:circles/features/follow_ups/domain/follow_up.dart';
import 'package:circles/features/people/domain/person.dart';
import 'package:circles/features/people/domain/person_rules.dart';
import 'package:circles/features/reminders/domain/reminder_rules.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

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
  }) = _ReminderSettings;
}

/// What a reminder is about. Only the type and the person's name ever reach
/// the notification text (BR-REM-03); a custom date's own `label` too.
@freezed
sealed class ReminderSubject with _$ReminderSubject {
  const factory date({
    required DateKind kind,
    required int daysBefore,
    String? label,
  }) = DateReminder;

  const factory followUp() = FollowUpReminder;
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

/// BR-REM-01/02/05/06: every reminder in the next [reminderWindowDays] days
/// after [now] (local), nearest first, at most [maxScheduledReminders].
/// Callers pass only active people (not archived/deleted) and their open
/// follow-ups / non-deleted dates.
List<PlannedReminder> remindersFor({
  required List<(ImportantDate, Person)> dates,
  required List<(FollowUp, Person)> followUps,
  required Map<String, ReminderRules> circleRules,
  required ReminderSettings settings,
  required DateTime now,
}) {
  if (!settings.enabled) return const [];
  final today = DateTime.utc(now.year, now.month, now.day);
  final windowEnd = today.add(const Duration(days: reminderWindowDays));
  DateTime at(DateTime day) =>
      DateTime(day.year, day.month, day.day, settings.hour, settings.minute);
  bool inWindow(DateTime day, DateTime when) =>
      when.isAfter(now) && day.isBefore(windowEnd);

  final result = <PlannedReminder>[];
  for (final (date, person) in dates) {
    for (final offset in effectiveOffsets(date, circleRules[person.circleId])) {
      // The occurrence whose reminder day is today or later.
      final occurrence = nextOccurrence(
        date,
        today.add(Duration(days: offset)),
      );
      if (occurrence == null) continue;
      final day = occurrence.subtract(Duration(days: offset));
      final when = at(day);
      if (!inWindow(day, when)) continue;
      result.add(
        PlannedReminder(
          id: _stableId('${date.id}:$offset'),
          sourceId: date.id,
          personId: person.id,
          personLabel: displayLabel(person),
          when: when,
          subject: ReminderSubject.date(
            kind: date.kind,
            daysBefore: offset,
            label: date.kind == DateKind.custom ? date.label : null,
          ),
        ),
      );
    }
  }
  for (final (f, person) in followUps) {
    if (!f.isOpen || !followUpNotifies(f, circleRules[person.circleId])) {
      continue;
    }
    final when = at(f.dueDate);
    if (!inWindow(f.dueDate, when)) continue;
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
  result.sort((a, b) => a.when.compareTo(b.when));
  return result.take(maxScheduledReminders).toList();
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
