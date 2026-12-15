import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:kinlines/core/utils/text_normalize.dart';
import 'package:kinlines/features/dates/domain/important_date.dart';

part 'date_rules.freezed.dart';

/// Days ahead the Upcoming tab looks (BR-DATE-05), today included.
const upcomingWindowDays = 60;

const maxDateLabelLength = 60;

enum DateError {
  invalidDay,
  labelRequired,
  yearRequired,
  secondBirthday,
  tooLong,
}

@freezed
sealed class DateValidation with _$DateValidation {
  /// [draft] is cleaned (trimmed label, recurrence forced where needed).
  const factory valid(DateDraft draft) = DateValid;

  const factory invalid(DateError error) = DateInvalid;
}

bool _isLeap(int y) => (y % 4 == 0 && y % 100 != 0) || y % 400 == 0;

int _daysInMonth(int month, {int? year}) => switch (month) {
  2 => (year == null || _isLeap(year)) ? 29 : 28,
  4 || 6 || 9 || 11 => 30,
  _ => 31,
};

/// BR-DATE-01/02. [existing] are the person's other dates; [editingId] is the
/// date being edited.
DateValidation validateDate(
  DateDraft input,
  List<ImportantDate> existing, {
  String? editingId,
}) {
  final label = input.label?.trim();
  final draft = input.copyWith(
    label: (label?.isEmpty ?? true) ? null : label,
    // Only custom dates may be one-off; the rest always repeat yearly.
    recurrence: input.kind == DateKind.custom
        ? input.recurrence
        : Recurrence.yearly,
  );
  final d = draft.date;
  if (d.month < 1 ||
      d.month > 12 ||
      d.day < 1 ||
      d.day > _daysInMonth(d.month, year: d.year)) {
    return const DateValidation.invalid(DateError.invalidDay);
  }
  if (draft.kind == DateKind.custom && draft.label == null) {
    return const DateValidation.invalid(DateError.labelRequired);
  }
  if ((draft.label?.length ?? 0) > maxDateLabelLength) {
    return const DateValidation.invalid(DateError.tooLong);
  }
  if (draft.recurrence == Recurrence.none && d.year == null) {
    return const DateValidation.invalid(DateError.yearRequired);
  }
  if (draft.kind == DateKind.birthday &&
      existing.any((e) => e.kind == DateKind.birthday && e.id != editingId)) {
    return const DateValidation.invalid(DateError.secondBirthday);
  }
  return DateValidation.valid(draft);
}

/// BR-DATE-02: whether "Birthday" may still be offered for a person.
bool canAddBirthday(List<ImportantDate> existing) =>
    !existing.any((e) => e.kind == DateKind.birthday);

/// The date's day in [year] (BR-REM-02: Feb 29 → Feb 28 in non-leap years).
DateTime _inYear(StoredDate d, int year) {
  final day = (d.month == 2 && d.day == 29 && !_isLeap(year)) ? 28 : d.day;
  return DateTime.utc(year, d.month, day);
}

/// BR-DATE-03: the next occurrence on or after [today] (a UTC midnight
/// value for the local calendar day), or null for a past one-off date.
DateTime? nextOccurrence(ImportantDate date, DateTime today) {
  if (date.recurrence == Recurrence.none) {
    final d = date.date;
    final when = DateTime.utc(d.year!, d.month, d.day);
    return when.isBefore(today) ? null : when;
  }
  final thisYear = _inYear(date.date, today.year);
  return thisYear.isBefore(today)
      ? _inYear(date.date, today.year + 1)
      : thisYear;
}

/// BR-DATE-04: age / years together on [occurrence], when the year is known.
int? yearsOn(ImportantDate date, DateTime occurrence) {
  final year = date.date.year;
  if (year == null) return null;
  final years = occurrence.year - year;
  return years >= 0 ? years : null;
}

enum UpcomingGroup { today, thisWeek, later }

/// A row of the Upcoming tab.
@freezed
abstract class UpcomingItem with _$UpcomingItem {
  const factory({
    required ImportantDate date,
    required String label,
    required DateTime occurrence,
    required int daysUntil,
    required UpcomingGroup group,
    int? years,
  }) = _UpcomingItem;
}

/// BR-DATE-05: next occurrences within [upcomingWindowDays] (today
/// included), sorted by date then person label, grouped.
List<UpcomingItem> upcoming(
  Iterable<(ImportantDate, String)> items,
  DateTime today,
) {
  final result = <UpcomingItem>[];
  for (final (date, label) in items) {
    final next = nextOccurrence(date, today);
    if (next == null) continue;
    final days = next.difference(today).inDays;
    if (days >= upcomingWindowDays) continue;
    result.add(
      UpcomingItem(
        date: date,
        label: label,
        occurrence: next,
        daysUntil: days,
        years: yearsOn(date, next),
        group: days == 0
            ? UpcomingGroup.today
            : days < 7
            ? UpcomingGroup.thisWeek
            : UpcomingGroup.later,
      ),
    );
  }
  return result..sort((a, b) {
    final byDate = a.occurrence.compareTo(b.occurrence);
    if (byDate != 0) return byDate;
    return normalizeText(a.label).compareTo(normalizeText(b.label));
  });
}

/// "Today" as a UTC-midnight value of the **local** calendar day.
DateTime calendarDay(DateTime local) =>
    DateTime.utc(local.year, local.month, local.day);
