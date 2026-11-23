import 'package:freezed_annotation/freezed_annotation.dart';

part 'follow_up.freezed.dart';

/// Stored by name (data-model.md).
enum FollowUpStatus {
  open,
  done,
  dismissed;

  static FollowUpStatus fromName(String name) =>
      values.asNameMap()[name] ?? FollowUpStatus.open;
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

    /// Null = follow the circle rule (BR-REM-06).
    bool? notify,
    String? completedByInteractionId,
  }) = _FollowUp;

  const new _();

  bool get isOpen => status == FollowUpStatus.open;
}

/// User input for creating or editing a follow-up.
@freezed
abstract class FollowUpDraft with _$FollowUpDraft {
  const factory({required DateTime dueDate, String? topics, bool? notify}) =
      _FollowUpDraft;

  factory fromFollowUp(FollowUp f) =>
      FollowUpDraft(dueDate: f.dueDate, topics: f.topics, notify: f.notify);
}
