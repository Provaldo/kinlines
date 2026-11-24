import 'dart:convert';

import 'package:circles/features/dates/domain/important_date.dart';
import 'package:circles/features/dates/domain/reminder_offset.dart';
import 'package:circles/features/follow_ups/domain/follow_up.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'reminder_rules.freezed.dart';

/// App defaults (BR-REM-01).
const defaultOffsets = <DateKind, List<ReminderOffset>>{
  DateKind.birthday: [ReminderOffset.oneWeek, ReminderOffset.onTheDay],
  DateKind.anniversary: [ReminderOffset.oneWeek, ReminderOffset.onTheDay],
  DateKind.nameDay: [ReminderOffset.onTheDay],
  DateKind.custom: [ReminderOffset.onTheDay],
};

/// A circle's reminder rules (F-007, owner request). Missing entries follow
/// the app defaults. Stored as JSON in `circles.reminder_rules`.
@freezed
abstract class ReminderRules with _$ReminderRules {
  const factory({
    @Default(<DateKind, List<ReminderOffset>>{})
    Map<DateKind, List<ReminderOffset>> dateOffsets,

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
          if (map[k.key] is List) k: offsetsFromJson(map[k.key]),
      },
      followUps: map['follow_up'] as bool?,
    );
  }

  bool get isDefault => dateOffsets.isEmpty && followUps == null;

  String toJsonString() => jsonEncode({
    for (final e in dateOffsets.entries)
      e.key.key: [
        for (final o in e.value) {'n': o.n, 'unit': o.unit.key},
      ],
    'follow_up': ?followUps,
  });

  /// This circle's offsets for [kind] (its own or the app default).
  List<ReminderOffset> offsetsFor(DateKind kind) =>
      dateOffsets[kind] ?? defaultOffsets[kind]!;

  bool get followUpsOn => followUps ?? true;
}

/// BR-REM-06: the date's explicit choice → its circle's rule → default.
List<ReminderOffset> effectiveOffsets(
  ImportantDate date,
  ReminderRules? circle,
) => date.reminders ?? (circle ?? const ReminderRules()).offsetsFor(date.kind);

/// BR-REM-06 for follow-ups: explicit `notify` → circle rule → on.
bool followUpNotifies(FollowUp f, ReminderRules? circle) =>
    f.notify ?? (circle ?? const ReminderRules()).followUpsOn;
