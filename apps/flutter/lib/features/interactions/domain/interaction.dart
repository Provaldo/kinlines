import 'package:freezed_annotation/freezed_annotation.dart';

part 'interaction.freezed.dart';

/// Channel of communication (glossary). Stored by [key].
enum Medium {
  call('call'),
  videoCall('video_call'),
  message('message'),
  socialMedia('social_media'),
  email('email'),
  inPerson('in_person'),
  other('other');

  new(this.key);

  final String key;

  static Medium fromKey(String key) =>
      values.firstWhere((m) => m.key == key, orElse: () => Medium.other);
}

/// Who reached out (BR-INT-01). Stored by name.
enum Initiator {
  me,
  them,
  unknown;

  static Initiator fromName(String name) =>
      values.asNameMap()[name] ?? Initiator.unknown;
}

/// A logged communication with a person (glossary).
@freezed
abstract class Interaction with _$Interaction {
  const factory({
    required String id,
    required String personId,
    required Medium medium,

    /// UTC.
    required DateTime occurredAt,
    required DateTime createdAt,
    @Default(Initiator.unknown) Initiator initiatedBy,
    String? notes,
  }) = _Interaction;
}

/// User input for logging or editing an interaction.
@freezed
abstract class InteractionDraft with _$InteractionDraft {
  const factory({
    required Medium medium,

    /// UTC.
    required DateTime occurredAt,
    @Default(Initiator.unknown) Initiator initiatedBy,
    String? notes,
  }) = _InteractionDraft;

  factory fromInteraction(Interaction i) => InteractionDraft(
    medium: i.medium,
    occurredAt: i.occurredAt,
    initiatedBy: i.initiatedBy,
    notes: i.notes,
  );
}
