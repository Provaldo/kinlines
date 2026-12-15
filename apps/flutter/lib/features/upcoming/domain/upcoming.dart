import 'package:kinlines/features/dates/domain/date_rules.dart';
import 'package:kinlines/features/dates/domain/important_date.dart';
import 'package:kinlines/features/follow_ups/domain/follow_up.dart';
import 'package:kinlines/features/follow_ups/domain/follow_up_rules.dart';

/// Upcoming v2 (F-021): rows per person per day and the month calendar.

extension AgendaEntryX on AgendaEntry {
  String get personId => switch (this) {
    AgendaDate(:final item) => item.date.personId,
    AgendaFollowUp(:final followUp) => followUp.personId,
  };
}

/// One person's items on one day (BR-UP-01): one row, each reason a line.
final class AgendaRow {
  const new({
    required this.personId,
    required this.daysUntil,
    required this.entries,
  });

  final String personId;
  final int daysUntil;
  final List<AgendaEntry> entries;

  AgendaGroup get group => entries.first.group;
  String get label => entries.first.label;
}

/// BR-UP-01: groups sorted [entries] into one row per person per day, keeping
/// the order of each row's first entry.
List<AgendaRow> agendaRows(List<AgendaEntry> entries) {
  final rows = <(String, int), List<AgendaEntry>>{};
  for (final e in entries) {
    (rows[(e.personId, e.daysUntil)] ??= []).add(e);
  }
  return [
    for (final MapEntry(key: (personId, days), value: list) in rows.entries)
      AgendaRow(personId: personId, daysUntil: days, entries: list),
  ];
}

/// BR-UP-03: what a calendar dot stands for.
enum DotKind { reconnect, birthday, nameDay, other }

DotKind dotKindOf(AgendaEntry e) => switch (e) {
  AgendaFollowUp() => DotKind.reconnect,
  AgendaDate(:final item) => switch (item.date.kind) {
    DateKind.birthday => DotKind.birthday,
    DateKind.nameDay => DotKind.nameDay,
    DateKind.anniversary || DateKind.custom => DotKind.other,
  },
};

/// BR-UP-02: at most this many dots on a day; more shows "3+".
const maxDayDots = 3;

/// BR-UP-02: each day of [month]'s items, from [today] on: dates (yearly ones
/// repeat in any year) and open follow-ups, in agenda order.
Map<DateTime, List<AgendaEntry>> calendarMonth({
  required DateTime month,
  required Iterable<(ImportantDate, String)> dates,
  required Iterable<(FollowUp, String)> followUps,
  required DateTime today,
}) {
  final first = DateTime.utc(month.year, month.month);
  final next = DateTime.utc(month.year, month.month + 1);
  if (!next.isAfter(today)) return const {};
  final from = first.isBefore(today) ? today : first;
  final days = <DateTime, List<AgendaEntry>>{};
  for (final (date, label) in dates) {
    final occurrence = nextOccurrence(date, from);
    if (occurrence == null || !occurrence.isBefore(next)) continue;
    final until = occurrence.difference(today).inDays;
    (days[occurrence] ??= []).add(
      AgendaDate(
        UpcomingItem(
          date: date,
          label: label,
          occurrence: occurrence,
          daysUntil: until,
          years: yearsOn(date, occurrence),
          group: until == 0
              ? UpcomingGroup.today
              : until < 7
              ? UpcomingGroup.thisWeek
              : UpcomingGroup.later,
        ),
      ),
    );
  }
  for (final (f, label) in followUps) {
    if (!f.isOpen || f.dueDate.isBefore(from) || !f.dueDate.isBefore(next)) {
      continue;
    }
    (days[f.dueDate] ??= []).add(
      AgendaFollowUp(f, label, f.dueDate.difference(today).inDays),
    );
  }
  for (final list in days.values) {
    list.sort(compareAgenda);
  }
  return days;
}
