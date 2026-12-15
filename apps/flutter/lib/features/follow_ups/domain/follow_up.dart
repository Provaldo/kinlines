import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:kinlines/core/utils/day_time.dart';

part 'follow_up.freezed.dart';

/// Stored by name (data-model.md).
enum FollowUpStatus {
  open,
  done,
  dismissed;

  static FollowUpStatus fromName(String name) =>
      values.asNameMap()[name] ?? FollowUpStatus.open;
}

/// Where a follow-up came from (F-016). Stored by name.
enum FollowUpOrigin {
  manual,
  weeklyPlan;

  /// Stored value (`weekly_plan`, data-model.md).
  String get key => switch (this) {
    manual => 'manual',
    weeklyPlan => 'weekly_plan',
  };

  static FollowUpOrigin fromKey(String key) =>
      key == 'weekly_plan' ? weeklyPlan : manual;
}

/// A planned future contact with optional topics (glossary). [dueDate] is a
/// local calendar **day** as a UTC-midnight value (F-006 decision).
@freezed
abstract class FollowUp with _$FollowUp {
  const factory({
    required String id,
    required String personId,
    required DateTime dueDate,
    required DateTime createdAt,
    @Default(FollowUpStatus.open) FollowUpStatus status,

    /// Private (BR-FU-05).
    String? topics,

    /// Remind on the day (BR-REM-06): Yes by default.
    @Default(true) bool notify,
    String? completedByInteractionId,

    /// Null = the daily reminder time (BR-PLAN-04).
    DayTime? dueTime,
    @Default(FollowUpOrigin.manual) FollowUpOrigin origin,
  }) = _FollowUp;

  const new _();

  bool get isOpen => status == FollowUpStatus.open;
}

/// User input for creating or editing a follow-up.
@freezed
abstract class FollowUpDraft with _$FollowUpDraft {
  const factory({
    required DateTime dueDate,
    String? topics,
    @Default(true) bool notify,
    DayTime? dueTime,

    /// Only used when creating; an update keeps the origin.
    @Default(FollowUpOrigin.manual) FollowUpOrigin origin,
  }) = _FollowUpDraft;

  factory fromFollowUp(FollowUp f) => FollowUpDraft(
    dueDate: f.dueDate,
    topics: f.topics,
    notify: f.notify,
    dueTime: f.dueTime,
    origin: f.origin,
  );
}
