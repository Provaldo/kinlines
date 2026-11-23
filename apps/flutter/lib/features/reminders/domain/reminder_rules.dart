import 'dart:convert';

import 'package:circles/features/dates/domain/important_date.dart';
import 'package:circles/features/follow_ups/domain/follow_up.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'reminder_rules.freezed.dart';

/// App defaults (BR-REM-01): days before the date to remind.
const defaultOffsets = <DateKind, List<int>>{
  DateKind.birthday: [7, 0],
  DateKind.anniversary: [7, 0],
  DateKind.nameDay: [0],
  DateKind.custom: [0],
};

/// The reminder choices offered in the UI.
const offsetChoices = <List<int>>[
  [],
  [0],
  [7, 0],
];

/// A circle's reminder rules (F-007, owner request). Missing entries follow
/// the app defaults. Stored as JSON in `circles.reminder_rules`.
@freezed
abstract class ReminderRules with _$ReminderRules {
  const factory({
    @Default(<DateKind, List<int>>{}) Map<DateKind, List<int>> dateOffsets,

    /// null = default (on).
    bool? followUps,
  }) = _ReminderRules;

  const new _();

  factory fromJsonString(String? json) {
    if (json == null || json.isEmpty) return const ReminderRules();
    final map = jsonDecode(json) as Map<String, dynamic>;
    return ReminderRules(
      dateOffsets: {
        for (final k in DateKind.values)
          if (map[k.key] is List)
            k: [for (final v in map[k.key] as List) v as int],
      },
      followUps: map['follow_up'] as bool?,
    );
  }

  bool get isDefault => dateOffsets.isEmpty && followUps == null;

  String toJsonString() => jsonEncode({
    for (final e in dateOffsets.entries) e.key.key: e.value,
    'follow_up': ?followUps,
  });

  /// This circle's offsets for [kind] (its own or the app default).
  List<int> offsetsFor(DateKind kind) =>
      dateOffsets[kind] ?? defaultOffsets[kind]!;

  bool get followUpsOn => followUps ?? true;
}

/// BR-REM-06: the date's explicit choice → its circle's rule → default.
List<int> effectiveOffsets(ImportantDate date, ReminderRules? circle) =>
    date.reminderOffsetsDays ??
    (circle ?? const ReminderRules()).offsetsFor(date.kind);

/// BR-REM-06 for follow-ups: explicit `notify` → circle rule → on.
bool followUpNotifies(FollowUp f, ReminderRules? circle) =>
    f.notify ?? (circle ?? const ReminderRules()).followUpsOn;
