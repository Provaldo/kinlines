import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:kinlines/features/dates/domain/reminder_offset.dart';

part 'important_date.freezed.dart';

enum DateKind {
  birthday('birthday'),
  anniversary('anniversary'),
  nameDay('name_day'),
  custom('custom');

  new(this.key);

  /// Stored value (data-model.md).
  final String key;

  static DateKind fromKey(String key) =>
      values.firstWhere((k) => k.key == key, orElse: () => DateKind.custom);
}

enum Recurrence { yearly, none }

/// A calendar day with an optional year (BR-DATE-01). Stored as
/// `YYYY-MM-DD`, or `--MM-DD` when the year is unknown.
@freezed
abstract class StoredDate with _$StoredDate {
  const factory(int month, int day, {int? year}) = _StoredDate;

  /// Parses the storage format; throws [FormatException] otherwise.
  factory parse(String s) {
    final m = _pattern.firstMatch(s);
    if (m == null) throw FormatException('Invalid stored date', s);
    final month = int.parse(m[2]!);
    final day = int.parse(m[3]!);
    if (month < 1 || month > 12 || day < 1 || day > 31) {
      throw FormatException('Invalid stored date', s);
    }
    return StoredDate(month, day, year: m[1] == null ? null : int.parse(m[1]!));
  }

  const new _();

  static final _pattern = RegExp(r'^(?:(\d{4})-|--)(\d{2})-(\d{2})$');

  String get storage {
    String two(int n) => n.toString().padLeft(2, '0');
    final y = year == null ? '-' : year!.toString().padLeft(4, '0');
    return '$y-${two(month)}-${two(day)}';
  }
}

/// A date tied to a person (glossary).
@freezed
abstract class ImportantDate with _$ImportantDate {
  const factory({
    required String id,
    required String personId,
    required DateKind kind,
    required StoredDate date,
    @Default(Recurrence.yearly) Recurrence recurrence,

    /// Required for [DateKind.custom].
    String? label,

    /// Explicit reminders ([] = off); null = follow the circle rule
    /// (BR-REM-06/08).
    List<ReminderOffset>? reminders,
  }) = _ImportantDate;
}

/// User input for creating or editing a date.
@freezed
abstract class DateDraft with _$DateDraft {
  const factory({
    required DateKind kind,
    required StoredDate date,
    @Default(Recurrence.yearly) Recurrence recurrence,
    String? label,

    /// null = circle default (BR-REM-06).
    List<ReminderOffset>? reminders,
  }) = _DateDraft;

  factory fromDate(ImportantDate d) => DateDraft(
    kind: d.kind,
    date: d.date,
    recurrence: d.recurrence,
    label: d.label,
    reminders: d.reminders,
  );
}
