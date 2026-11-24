import 'dart:convert';

import 'package:freezed_annotation/freezed_annotation.dart';

part 'reminder_offset.freezed.dart';

/// The unit of a reminder "before" a date (BR-REM-08).
enum ReminderUnit {
  hour('hour'),
  day('day'),
  week('week'),
  month('month');

  new(this.key);

  /// Stored value.
  final String key;

  static ReminderUnit fromKey(String key) =>
      values.firstWhere((u) => u.key == key);
}

/// Largest `n` the picker offers (0–9, owner decision).
const maxReminderAmount = 9;

/// At most this many reminders per date (BR-REM-08).
const maxRemindersPerDate = 5;

/// One reminder: [n] [unit]s before a date (BR-REM-08). Days, weeks and months
/// fire at the daily reminder time; hours count back from 00:00 on the day.
@freezed
abstract class ReminderOffset with _$ReminderOffset {
  const factory({required int n, required ReminderUnit unit}) = _ReminderOffset;

  const new _();

  static const onTheDay = ReminderOffset(n: 0, unit: ReminderUnit.day);
  static const oneWeek = ReminderOffset(n: 1, unit: ReminderUnit.week);

  /// 0 weeks / 0 months are the same as "on the day".
  ReminderOffset get normalized =>
      n == 0 && (unit == ReminderUnit.week || unit == ReminderUnit.month)
      ? onTheDay
      : this;
}

/// Adds [offset] to [set] (normalized, no duplicates, at most
/// [maxRemindersPerDate]); returns the set unchanged otherwise.
List<ReminderOffset> addOffset(
  List<ReminderOffset> set,
  ReminderOffset offset,
) {
  final o = offset.normalized;
  if (set.contains(o) || set.length >= maxRemindersPerDate) return set;
  return [...set, o];
}

/// `[{"n":1,"unit":"week"}, …]`; null stays null ("follow the circle").
String? encodeOffsets(List<ReminderOffset>? set) => set == null
    ? null
    : jsonEncode([
        for (final o in set) {'n': o.n, 'unit': o.unit.key},
      ]);

List<ReminderOffset>? decodeOffsets(String? json) =>
    json == null ? null : offsetsFromJson(jsonDecode(json));

/// From decoded JSON (a list of `{n, unit}` maps).
List<ReminderOffset> offsetsFromJson(Object? list) => [
  for (final item in list! as List)
    ReminderOffset(
      n: (item as Map<String, dynamic>)['n'] as int,
      unit: ReminderUnit.fromKey(item['unit'] as String),
    ),
];
