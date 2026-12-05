import 'package:circles/core/utils/text_normalize.dart';
import 'package:circles/features/dates/domain/date_rules.dart';
import 'package:circles/features/follow_ups/domain/follow_up.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'follow_up_rules.freezed.dart';

const maxTopicsLength = 2000;

enum FollowUpError { pastDay, tooLong }

@freezed
sealed class FollowUpValidation with _$FollowUpValidation {
  /// [draft] is cleaned (trimmed topics, empty → null).
  const factory valid(FollowUpDraft draft) = FollowUpValid;

  const factory invalid(FollowUpError error) = FollowUpInvalid;
}

/// BR-FU-01: today or later (an overdue follow-up being edited may keep its
/// [originalDueDate]); topics optional, trimmed.
FollowUpValidation validateFollowUp(
  FollowUpDraft input, {
  required DateTime today,
  DateTime? originalDueDate,
}) {
  final topics = input.topics?.trim();
  final draft = input.copyWith(
    topics: (topics?.isEmpty ?? true) ? null : topics,
  );
  final keepsOriginal = draft.dueDate == originalDueDate;
  if (draft.dueDate.isBefore(today) && !keepsOriginal) {
    return const FollowUpValidation.invalid(FollowUpError.pastDay);
  }
  if ((draft.topics?.length ?? 0) > maxTopicsLength) {
    return const FollowUpValidation.invalid(FollowUpError.tooLong);
  }
  return FollowUpValidation.valid(draft);
}

enum QuickDay { today, tomorrow, inAWeek }

/// The day for a quick choice in the follow-up sheet.
DateTime quickDay(QuickDay q, DateTime today) => switch (q) {
  QuickDay.today => today,
  QuickDay.tomorrow => DateTime.utc(today.year, today.month, today.day + 1),
  QuickDay.inAWeek => DateTime.utc(today.year, today.month, today.day + 7),
};

enum RescheduleOption { tomorrow, weekend, nextWeek }

/// BR-FU-06: the quick days to move a follow-up to, in order, leaving out an
/// option that lands on the same day as an earlier one.
List<(RescheduleOption, DateTime)> rescheduleOptions(DateTime today) {
  DateTime plus(int days) =>
      DateTime.utc(today.year, today.month, today.day + days);
  final toSaturday = today.weekday == DateTime.saturday
      ? 1 // Sunday
      : (DateTime.saturday - today.weekday) % 7;
  final toMonday = (8 - today.weekday) % 7;
  final options = [
    (RescheduleOption.tomorrow, plus(1)),
    (RescheduleOption.weekend, plus(toSaturday)),
    (RescheduleOption.nextWeek, plus(toMonday == 0 ? 7 : toMonday)),
  ];
  final seen = <DateTime>{};
  return [
    for (final o in options)
      if (seen.add(o.$2)) o,
  ];
}

/// BR-FU-02: days overdue (0 when not overdue or not open).
int overdueDays(FollowUp f, DateTime today) {
  if (!f.isOpen || !f.dueDate.isBefore(today)) return 0;
  return today.difference(f.dueDate).inDays;
}

/// BR-REM-04: [personId]'s open follow-ups due today or earlier.
List<FollowUp> dueForCompletion(
  Iterable<FollowUp> followUps,
  String personId,
  DateTime today,
) => [
  for (final f in followUps)
    if (f.personId == personId && f.isOpen && !f.dueDate.isAfter(today)) f,
];

enum AgendaGroup { overdue, today, thisWeek, later }

/// A row of the Upcoming tab: a date or a follow-up (BR-FU-03).
sealed class AgendaEntry {
  const new();

  String get label;
  AgendaGroup get group;

  /// Negative when overdue.
  int get daysUntil;
}

final class AgendaDate extends AgendaEntry {
  const new(this.item);

  final UpcomingItem item;

  @override
  String get label => item.label;

  @override
  int get daysUntil => item.daysUntil;

  @override
  AgendaGroup get group => switch (item.group) {
    UpcomingGroup.today => AgendaGroup.today,
    UpcomingGroup.thisWeek => AgendaGroup.thisWeek,
    UpcomingGroup.later => AgendaGroup.later,
  };
}

final class AgendaFollowUp extends AgendaEntry {
  const new(this.followUp, this.label, this.daysUntil);

  final FollowUp followUp;

  @override
  final String label;

  @override
  final int daysUntil;

  @override
  AgendaGroup get group => daysUntil < 0
      ? AgendaGroup.overdue
      : daysUntil == 0
      ? AgendaGroup.today
      : daysUntil < 7
      ? AgendaGroup.thisWeek
      : AgendaGroup.later;
}

/// BR-FU-03: overdue follow-ups first (oldest first), then follow-ups within
/// the Upcoming window merged with [dates]; on the same day follow-ups come
/// before dates, then by label.
List<AgendaEntry> agenda({
  required List<UpcomingItem> dates,
  required Iterable<(FollowUp, String)> followUps,
  required DateTime today,
}) {
  final entries = <AgendaEntry>[
    for (final d in dates) AgendaDate(d),
    for (final (f, label) in followUps)
      if (f.isOpen && f.dueDate.difference(today).inDays < upcomingWindowDays)
        AgendaFollowUp(f, label, f.dueDate.difference(today).inDays),
  ];
  return entries..sort((a, b) {
    final byDay = a.daysUntil.compareTo(b.daysUntil);
    if (byDay != 0) return byDay;
    if (a is AgendaFollowUp && b is AgendaDate) return -1;
    if (a is AgendaDate && b is AgendaFollowUp) return 1;
    return normalizeText(a.label).compareTo(normalizeText(b.label));
  });
}
