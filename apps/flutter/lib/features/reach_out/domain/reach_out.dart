import 'package:circles/core/utils/text_normalize.dart';
import 'package:circles/features/dates/domain/date_rules.dart';
import 'package:circles/features/dates/domain/important_date.dart';
import 'package:circles/features/follow_ups/domain/follow_up.dart';
import 'package:circles/features/goals/domain/goal.dart';
import 'package:circles/features/goals/domain/goal_rules.dart';
import 'package:circles/features/people/domain/person.dart';
import 'package:circles/features/people/domain/person_rules.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'reach_out.freezed.dart';

/// Sections of the Reach out tab, in display order (BR-REACH-01).
enum ReachOutSection { today, thisWeek, overdue, dueToday, comingUp }

/// Why someone is on the list (BR-REACH-02).
@freezed
sealed class ReachOutReason with _$ReachOutReason {
  /// An important date today.
  const factory date(ImportantDate date) = DateReason;

  /// A follow-up due today or earlier.
  const factory followUp(FollowUp followUp) = FollowUpReason;

  /// Planned this week (F-016, BR-REACH-03).
  const factory planned(FollowUp followUp) = PlannedReason;

  /// Their contact goal is due soon, due today or overdue.
  const factory goal(ContactStatus status, CommunicationGoal goal) = GoalReason;
}

@freezed
abstract class ReachOutEntry with _$ReachOutEntry {
  const factory({
    required Person person,
    required ReachOutSection section,
    required List<ReachOutReason> reasons,
  }) = _ReachOutEntry;
}

/// BR-REACH-01/02: who to reach out to on [today]. Callers pass only active
/// people (BR-GOAL-06), their non-deleted dates and open follow-ups, and each
/// person's effective goal + status.
List<ReachOutEntry> reachOut({
  required List<Person> people,
  required Map<String, (CommunicationGoal?, ContactStatus)> statuses,
  required List<(ImportantDate, Person)> dates,
  required List<(FollowUp, Person)> followUps,
  required DateTime today,

  /// BR-REACH-03: this week's planned items from tomorrow on, in display
  /// order (`thisWeekItems`).
  List<(FollowUp, Person)> planned = const [],
}) {
  final todayReasons = <String, List<ReachOutReason>>{};
  for (final (d, p) in dates) {
    if (nextOccurrence(d, today) == today) {
      (todayReasons[p.id] ??= []).add(ReachOutReason.date(d));
    }
  }
  for (final (f, p) in followUps) {
    if (f.isOpen && !f.dueDate.isAfter(today)) {
      (todayReasons[p.id] ??= []).add(ReachOutReason.followUp(f));
    }
  }

  final plannedOrder = <String, int>{};
  final plannedReasons = <String, List<ReachOutReason>>{};
  for (final (f, p) in planned) {
    plannedOrder.putIfAbsent(p.id, () => plannedOrder.length);
    (plannedReasons[p.id] ??= []).add(ReachOutReason.planned(f));
  }

  final entries = <(ReachOutEntry, double)>[];
  for (final p in people) {
    // BR-REACH-03: planned this week (and nothing today) → This week only.
    if (!todayReasons.containsKey(p.id) && plannedReasons.containsKey(p.id)) {
      entries.add((
        ReachOutEntry(
          person: p,
          section: ReachOutSection.thisWeek,
          reasons: plannedReasons[p.id]!,
        ),
        plannedOrder[p.id]!.toDouble(),
      ));
      continue;
    }
    final (goal, status) =
        statuses[p.id] ?? (null, const ContactStatus.noGoal());
    final goalSection = switch (status) {
      Overdue() => ReachOutSection.overdue,
      DueToday() => ReachOutSection.dueToday,
      DueSoon() => ReachOutSection.comingUp,
      _ => null,
    };
    final reasons = [
      ...?todayReasons[p.id],
      if (goalSection != null && goal != null)
        ReachOutReason.goal(status, goal),
    ];
    if (reasons.isEmpty) continue;
    final section = todayReasons.containsKey(p.id)
        ? ReachOutSection.today
        : goalSection!;
    // Secondary order within a section (lower first).
    final rank = switch (status) {
      Overdue(:final days) when section == ReachOutSection.overdue =>
        -overdueRatio(goal!, days),
      DueSoon(:final dueIn) when section == ReachOutSection.comingUp =>
        dueIn.toDouble(),
      _ => 0.0,
    };
    entries.add((
      ReachOutEntry(person: p, section: section, reasons: reasons),
      rank,
    ));
  }
  entries.sort((a, b) {
    final bySection = a.$1.section.index.compareTo(b.$1.section.index);
    if (bySection != 0) return bySection;
    final byRank = a.$2.compareTo(b.$2);
    if (byRank != 0 || a.$1.section == ReachOutSection.thisWeek) return byRank;
    return normalizeText(displayLabel(a.$1.person))
        .compareTo(normalizeText(displayLabel(b.$1.person)));
  });
  return [for (final (e, _) in entries) e];
}

/// Days the daily summary looks ahead (BR-REM-07).
const summaryDays = 7;

/// BR-REM-07: for each of the next [summaryDays] days (from [today]), how many
/// people will be Overdue or Due today if nobody is contacted meanwhile.
Map<DateTime, int> summaryCountsFor({
  required List<({CommunicationGoal goal, DateTime startDay})> goals,
  required DateTime today,
}) => {
  for (var i = 0; i < summaryDays; i++)
    today.add(Duration(days: i)): goals.where((g) {
      final s = contactStatus(
        goal: g.goal,
        lastContactDay: g.startDay,
        addedDay: g.startDay,
        today: today.add(Duration(days: i)),
      );
      return s is Overdue || s is DueToday;
    }).length,
};
