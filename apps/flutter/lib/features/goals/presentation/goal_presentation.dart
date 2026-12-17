import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/features/goals/domain/goal.dart';
import 'package:kinlines/features/goals/domain/goal_rules.dart';
import 'package:material_ui/material_ui.dart';

extension GoalTextsX on BuildContext {
  /// "2 per month".
  String goalSummary(CommunicationGoal g) => switch (g.period) {
    CadencePeriod.week => l10n.goal_perWeek(g.count),
    CadencePeriod.month => l10n.goal_perMonth(g.count),
    CadencePeriod.quarter => l10n.goal_perQuarter(g.count),
    CadencePeriod.year => l10n.goal_perYear(g.count),
  };

  String periodLabel(CadencePeriod p) => switch (p) {
    CadencePeriod.week => l10n.goal_periodWeek,
    CadencePeriod.month => l10n.goal_periodMonth,
    CadencePeriod.quarter => l10n.goal_periodQuarter,
    CadencePeriod.year => l10n.goal_periodYear,
  };

  /// "About every 15 days" / "About every 2 weeks" (BR-GOAL-01).
  String goalEvery(CommunicationGoal g) {
    final days = dueOffsetDays(g);
    return days >= 7 && days % 7 == 0
        ? l10n.goal_everyWeeks(days ~/ 7)
        : l10n.goal_everyDays(days);
  }

  /// "Due in 3 days", "Due today", "Overdue · 2 days"; null without a goal.
  String? statusText(ContactStatus s) => switch (s) {
    OnTrack(:final dueIn) || DueSoon(:final dueIn) => l10n.status_dueIn(dueIn),
    DueToday() => l10n.status_due,
    Overdue(:final days) => l10n.status_overdueDays(days),
    NoGoal() => null,
  };

  /// The text next to a status badge ([badgeOf]), without repeating the
  /// badge: "Due in 3 days", nothing for "Due today", "for 11 days" after
  /// "Waiting". Null when the badge says it all or there is no goal.
  String? statusDetail(ContactStatus s) => switch (s) {
    OnTrack(:final dueIn) || DueSoon(:final dueIn) => l10n.status_dueIn(dueIn),
    DueToday() || NoGoal() => null,
    Overdue(:final days) => l10n.status_overdueFor(days),
  };
}

/// The design-system badge for a status (null: no badge).
StatusBadgeKind? badgeOf(ContactStatus s) => switch (s) {
  OnTrack() => StatusBadgeKind.onTrack,
  DueSoon() => StatusBadgeKind.dueSoon,
  DueToday() => StatusBadgeKind.due,
  Overdue() => StatusBadgeKind.overdue,
  NoGoal() => null,
};
