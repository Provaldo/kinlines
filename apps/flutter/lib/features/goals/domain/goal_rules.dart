import 'package:circles/features/circles/domain/circle.dart';
import 'package:circles/features/goals/domain/goal.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'goal_rules.freezed.dart';

/// BR-GOAL-07: default goals of the seeded circles (owner, 2026-11-23).
/// Missing = no goal.
const defaultGoals = <DefaultCircle, CommunicationGoal>{
  DefaultCircle.closeFriends: CommunicationGoal(
    count: 1,
    period: CadencePeriod.week,
  ),
  DefaultCircle.family: CommunicationGoal(count: 1, period: CadencePeriod.week),
  DefaultCircle.romantic: CommunicationGoal(
    count: 1,
    period: CadencePeriod.week,
  ),
  DefaultCircle.flirts: CommunicationGoal(count: 1, period: CadencePeriod.week),
  DefaultCircle.friends: CommunicationGoal(
    count: 2,
    period: CadencePeriod.month,
  ),
  DefaultCircle.business: CommunicationGoal(
    count: 1,
    period: CadencePeriod.quarter,
  ),
};

/// BR-GOAL-01: the target interval in (fractional) days.
double targetIntervalDays(CommunicationGoal goal) =>
    goal.period.days / goal.count;

/// BR-GOAL-01: whole days from the last contact to the due day (half up, ≥ 1).
int dueOffsetDays(CommunicationGoal goal) {
  final days = (targetIntervalDays(goal) + 0.5).floor();
  return days < 1 ? 1 : days;
}

/// BR-GOAL-02: the person's goal (if any) decides; otherwise the circle's.
CommunicationGoal? effectiveGoal({
  required CommunicationGoal? person,
  required CommunicationGoal? circle,
}) {
  if (person != null) return person.enabled ? person : null;
  return circle != null && circle.enabled ? circle : null;
}

/// BR-GOAL-04.
@freezed
sealed class ContactStatus with _$ContactStatus {
  const factory onTrack({required int dueIn}) = OnTrack;
  const factory dueSoon({required int dueIn}) = DueSoon;
  const factory dueToday() = DueToday;
  const factory overdue({required int days}) = Overdue;
  const factory noGoal() = NoGoal;
}

/// BR-GOAL-03/04. All days are UTC-midnight calendar days (local dates).
ContactStatus contactStatus({
  required CommunicationGoal? goal,
  required DateTime? lastContactDay,
  required DateTime addedDay,
  required DateTime today,
}) {
  if (goal == null) return const ContactStatus.noGoal();
  final start = lastContactDay ?? addedDay;
  final due = start.add(Duration(days: dueOffsetDays(goal)));
  final dueIn = due.difference(today).inDays;
  if (dueIn < 0) return ContactStatus.overdue(days: -dueIn);
  if (dueIn == 0) return const ContactStatus.dueToday();
  final soonWindow = (targetIntervalDays(goal) * 0.2 + 0.5).floor();
  return dueIn <= (soonWindow < 1 ? 1 : soonWindow)
      ? ContactStatus.dueSoon(dueIn: dueIn)
      : ContactStatus.onTrack(dueIn: dueIn);
}

/// BR-REACH-01: how overdue relative to the interval (higher = more urgent).
double overdueRatio(CommunicationGoal goal, int overdueDays) =>
    overdueDays / targetIntervalDays(goal);
