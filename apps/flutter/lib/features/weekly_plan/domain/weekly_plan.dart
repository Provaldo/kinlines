import 'package:circles/core/utils/day_time.dart';
import 'package:circles/core/utils/text_normalize.dart';
import 'package:circles/features/dates/domain/date_rules.dart';
import 'package:circles/features/dates/domain/important_date.dart';
import 'package:circles/features/follow_ups/domain/follow_up.dart';
import 'package:circles/features/goals/domain/goal_rules.dart';
import 'package:circles/features/people/domain/person.dart';
import 'package:circles/features/people/domain/person_rules.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'weekly_plan.freezed.dart';

/// Days are calendar days as UTC-midnight values (like `calendarDay`).

/// Settings → Reminders → Weekly planning (F-016).
@freezed
abstract class WeeklyPlanSettings with _$WeeklyPlanSettings {
  const factory({
    @Default(true) bool enabled,

    /// ISO weekday 1 (Monday) – 7 (Sunday).
    @Default(DateTime.sunday) int weekday,
    @Default(DayTime(19, 0)) DayTime time,

    /// Monday of the last week a plan was saved for (BR-PLAN-05).
    DateTime? lastSavedWeek,

    /// Monday of the week whose card was dismissed (BR-PLAN-05).
    DateTime? cardDismissedWeek,
  }) = _WeeklyPlanSettings;
}

/// Favorites not contacted for this many days are suggested (BR-PLAN-02).
const favoriteQuietDays = 30;

/// At most this many suggestions (BR-PLAN-02).
const maxPlanSuggestions = 10;

DateTime _addDays(DateTime day, int n) =>
    DateTime.utc(day.year, day.month, day.day + n);

/// The Monday of [day]'s week (weeks run Monday–Sunday, BR-PLAN-03).
DateTime weekStart(DateTime day) => _addDays(day, 1 - day.weekday);

/// The most recent planning day on or before [today].
DateTime lastPlanningDay(DateTime today, int weekday) =>
    _addDays(today, -((today.weekday - weekday) % 7));

/// The week a plan made on [today] is for (BR-PLAN-03): planning on a
/// weekend day plans the next week, otherwise the current one. A plan made
/// on the planning day stays the target until a new week starts.
DateTime planWeek(DateTime today, WeeklyPlanSettings s) {
  final planningDay = lastPlanningDay(today, s.weekday);
  final fromPlanning = planningDay.weekday >= DateTime.saturday
      ? _addDays(weekStart(planningDay), 7)
      : weekStart(planningDay);
  final current = weekStart(today);
  return fromPlanning.isAfter(current) ? fromPlanning : current;
}

/// The last day (Sunday) of the plan week.
DateTime planWeekEnd(DateTime today, WeeklyPlanSettings s) =>
    _addDays(planWeek(today, s), 6);

/// The days a person can be planned on: today until the plan week's Sunday.
List<DateTime> planDays(DateTime today, WeeklyPlanSettings s) {
  final end = planWeekEnd(today, s);
  return [for (var d = today; !d.isAfter(end); d = _addDays(d, 1)) d];
}

/// BR-PLAN-05: show the "Plan your week" card on Reach out: only on the
/// planning day itself, until the plan is saved or the card dismissed
/// (owner 2026-12-01: don't overstimulate).
bool showPlanCard(DateTime today, WeeklyPlanSettings s) {
  if (!s.enabled || today.weekday != s.weekday) return false;
  final week = planWeek(today, s);
  return s.lastSavedWeek != week && s.cardDismissedWeek != week;
}

/// "Last week" for "Who you connected with" (BR-PLAN-03): the week before
/// the plan week, as `[from, to)` days.
(DateTime, DateTime) lastWeekRange(DateTime today, WeeklyPlanSettings s) {
  final week = planWeek(today, s);
  return (_addDays(week, -7), week);
}

/// Planned items still open from before (BR-PLAN-03): open weekly-plan
/// follow-ups due before today and before the plan week, oldest first.
List<(FollowUp, Person)> carryOver(
  List<(FollowUp, Person)> followUps,
  DateTime today,
  WeeklyPlanSettings s,
) {
  final week = planWeek(today, s);
  return [
    for (final e in followUps)
      if (e.$1.isOpen &&
          e.$1.origin == FollowUpOrigin.weeklyPlan &&
          e.$1.dueDate.isBefore(today) &&
          e.$1.dueDate.isBefore(week))
        e,
  ]..sort((a, b) => a.$1.dueDate.compareTo(b.$1.dueDate));
}

/// The current plan (BR-PLAN-03): person id → their open weekly-plan
/// follow-up due from [today] to the plan week's end (the earliest one).
Map<String, FollowUp> currentPlan(
  List<(FollowUp, Person)> followUps,
  DateTime today,
  WeeklyPlanSettings s,
) {
  final end = planWeekEnd(today, s);
  final sorted = [
    for (final (f, _) in followUps)
      if (f.isOpen &&
          f.origin == FollowUpOrigin.weeklyPlan &&
          !f.dueDate.isBefore(today) &&
          !f.dueDate.isAfter(end))
        f,
  ]..sort((a, b) => a.dueDate.compareTo(b.dueDate));
  final plan = <String, FollowUp>{};
  for (final f in sorted) {
    plan.putIfAbsent(f.personId, () => f);
  }
  return plan;
}

/// Why someone is suggested (BR-PLAN-02), in priority order.
@freezed
sealed class PlanReason with _$PlanReason {
  /// An important date on [day].
  const factory date(ImportantDate date, DateTime day) = PlanDateReason;

  /// An open follow-up (due in the plan days or overdue).
  const factory followUp(FollowUp followUp) = PlanFollowUpReason;

  /// Their contact goal: Overdue, Due today or Due soon.
  const factory goal(ContactStatus status) = PlanGoalReason;

  /// A favorite not contacted for [days] days.
  const factory quietFavorite(int days) = PlanFavoriteReason;
}

@freezed
abstract class PlanSuggestion with _$PlanSuggestion {
  const factory(Person person, PlanReason reason) = _PlanSuggestion;
}

/// BR-PLAN-02: suggestions for a plan made on [today]. Callers pass active
/// people only (not archived / deleted) with their dates, open follow-ups,
/// goal statuses and last contact (UTC instants).
List<PlanSuggestion> planSuggestions({
  required List<Person> people,
  required Map<String, ContactStatus> statuses,
  required List<(ImportantDate, Person)> dates,
  required List<(FollowUp, Person)> followUps,
  required Map<String, DateTime> lastContacted,
  required DateTime today,
  required WeeklyPlanSettings settings,
}) {
  final end = planWeekEnd(today, settings);
  final ranked = <String, (int, int, PlanReason)>{};
  void offer(String personId, int priority, int order, PlanReason reason) {
    final cur = ranked[personId];
    if (cur == null ||
        priority < cur.$1 ||
        (priority == cur.$1 && order < cur.$2)) {
      ranked[personId] = (priority, order, reason);
    }
  }

  for (final (d, p) in dates) {
    final next = nextOccurrence(d, today);
    if (next != null && !next.isAfter(end)) {
      offer(p.id, 0, next.difference(today).inDays, PlanReason.date(d, next));
    }
  }
  for (final (f, p) in followUps) {
    if (f.isOpen &&
        f.origin != FollowUpOrigin.weeklyPlan &&
        !f.dueDate.isAfter(end)) {
      offer(
        p.id,
        1,
        f.dueDate.difference(today).inDays,
        PlanReason.followUp(f),
      );
    }
  }
  for (final p in people) {
    final status = statuses[p.id];
    switch (status) {
      case Overdue(:final days):
        offer(p.id, 2, -days, PlanReason.goal(status));
      case DueToday():
        offer(p.id, 3, 0, PlanReason.goal(status));
      case DueSoon(:final dueIn):
        offer(p.id, 3, dueIn, PlanReason.goal(status));
      default:
        break;
    }
    if (p.isFavorite) {
      final since = calendarDay((lastContacted[p.id] ?? p.createdAt).toLocal());
      final days = today.difference(since).inDays;
      if (days >= favoriteQuietDays) {
        offer(p.id, 4, -days, PlanReason.quietFavorite(days));
      }
    }
  }

  final byId = {for (final p in people) p.id: p};
  final list =
      [
        for (final MapEntry(key: id, value: r) in ranked.entries)
          if (byId[id] case final person?) (person, r),
      ]..sort((a, b) {
        final byPriority = a.$2.$1.compareTo(b.$2.$1);
        if (byPriority != 0) return byPriority;
        final byOrder = a.$2.$2.compareTo(b.$2.$2);
        if (byOrder != 0) return byOrder;
        return normalizeText(displayLabel(a.$1))
            .compareTo(normalizeText(displayLabel(b.$1)));
      });
  return [
    for (final (person, r) in list.take(maxPlanSuggestions))
      PlanSuggestion(person, r.$3),
  ];
}

/// One person in the plan being edited.
@freezed
abstract class PlanChoice with _$PlanChoice {
  const factory({
    required String personId,
    required DateTime day,
    DayTime? time,
    String? note,
  }) = _PlanChoice;
}

/// What saving the plan does (BR-PLAN-03).
@freezed
abstract class PlanChanges with _$PlanChanges {
  const factory({
    @Default([]) List<(String personId, FollowUpDraft draft)> create,
    @Default([]) List<(String followUpId, FollowUpDraft draft)> update,
    @Default([]) List<String> dismiss,
  }) = _PlanChanges;
}

/// BR-PLAN-03: [existing] is the [currentPlan]; [chosen] the people picked
/// now. Already planned people are updated (keeping their reminder choice),
/// new ones created, and people no longer chosen dismissed. Notes are
/// trimmed, empty → null.
PlanChanges diffPlan(Map<String, FollowUp> existing, List<PlanChoice> chosen) {
  String? clean(String? note) {
    final t = note?.trim();
    return (t == null || t.isEmpty) ? null : t;
  }

  final creates = <(String, FollowUpDraft)>[];
  final updates = <(String, FollowUpDraft)>[];
  final chosenIds = <String>{};
  for (final c in chosen) {
    if (!chosenIds.add(c.personId)) continue;
    final draft = FollowUpDraft(
      dueDate: c.day,
      dueTime: c.time,
      topics: clean(c.note),
      origin: FollowUpOrigin.weeklyPlan,
    );
    final cur = existing[c.personId];
    if (cur == null) {
      creates.add((c.personId, draft));
    } else if (cur.dueDate != draft.dueDate ||
        cur.dueTime != draft.dueTime ||
        cur.topics != draft.topics) {
      updates.add((cur.id, draft.copyWith(notify: cur.notify)));
    }
  }
  return PlanChanges(
    create: creates,
    update: updates,
    dismiss: [
      for (final MapEntry(key: personId, value: f) in existing.entries)
        if (!chosenIds.contains(personId)) f.id,
    ],
  );
}

/// BR-REACH-03: open weekly-plan follow-ups from tomorrow to the plan week's
/// end, by day, then time (untimed last), then name.
List<(FollowUp, Person)> thisWeekItems(
  List<(FollowUp, Person)> followUps,
  DateTime today,
  WeeklyPlanSettings s,
) {
  final end = planWeekEnd(today, s);
  return [
    for (final e in followUps)
      if (e.$1.isOpen &&
          e.$1.origin == FollowUpOrigin.weeklyPlan &&
          e.$1.dueDate.isAfter(today) &&
          !e.$1.dueDate.isAfter(end))
        e,
  ]..sort((a, b) {
    final byDay = a.$1.dueDate.compareTo(b.$1.dueDate);
    if (byDay != 0) return byDay;
    final ta = a.$1.dueTime;
    final tb = b.$1.dueTime;
    if (ta != tb) {
      if (ta == null) return 1;
      if (tb == null) return -1;
      return ta.compareTo(tb);
    }
    return normalizeText(displayLabel(a.$2))
        .compareTo(normalizeText(displayLabel(b.$2)));
  });
}

/// BR-PLAN-01: when the "Plan your week" notifications fire, local times
/// after [now] and before [until].
List<DateTime> planReminderTimes(
  WeeklyPlanSettings s,
  DateTime now,
  DateTime until,
) {
  if (!s.enabled) return const [];
  final today = DateTime.utc(now.year, now.month, now.day);
  final times = <DateTime>[];
  for (
    var d = _addDays(today, (s.weekday - today.weekday) % 7);
    s.time.on(d).isBefore(until);
    d = _addDays(d, 7)
  ) {
    if (s.time.on(d).isAfter(now)) times.add(s.time.on(d));
  }
  return times;
}
