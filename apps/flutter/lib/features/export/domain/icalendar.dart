import 'dart:convert';

import 'package:kinlines/features/dates/domain/important_date.dart';

/// One all-day event of the calendar file (BR-EXPORT-02).
class CalendarEvent {
  const new({
    required this.dateId,
    required this.title,
    required this.date,
    required this.recurrence,
  });

  /// The [ImportantDate.id]: the event's `UID` comes from it.
  final String dateId;
  final String title;
  final StoredDate date;
  final Recurrence recurrence;
}

/// BR-EXPORT-02: an iCalendar file (RFC 5545) of all-day events, no alarms.
///
/// [stamp] is the export time (`DTSTAMP`); [currentYear] is where a yearly
/// date without a year starts.
String encodeCalendar(
  List<CalendarEvent> events, {
  required DateTime stamp,
  required int currentYear,
}) {
  final lines = <String>[
    'BEGIN:VCALENDAR',
    'VERSION:2.0',
    'PRODID:-//Kinlines//Export//EN',
    'CALSCALE:GREGORIAN',
    'METHOD:PUBLISH',
    for (final e in events) ..._event(e, stamp.toUtc(), currentYear),
    'END:VCALENDAR',
  ];
  return lines.map((l) => '${foldIcsLine(l)}\r\n').join();
}

/// The event's `UID`: the same date always gets the same one (AC5).
String eventUid(String dateId) => '$dateId@app.kinlines';

List<String> _event(CalendarEvent e, DateTime stamp, int currentYear) {
  final d = e.date;
  final yearly = e.recurrence == Recurrence.yearly;
  final feb29 = d.month == 2 && d.day == 29;
  final year = d.year ?? currentYear;
  // A year without 29 February (only possible when the year is unknown)
  // starts on the 28th, which the rule below also gives.
  final start = feb29 && !_isLeap(year)
      ? DateTime.utc(year, 2, 28)
      : DateTime.utc(year, d.month, d.day);
  final end = start.add(const Duration(days: 1));
  return [
    'BEGIN:VEVENT',
    'UID:${eventUid(e.dateId)}',
    'DTSTAMP:${_stamp(stamp)}',
    'DTSTART;VALUE=DATE:${_day(start)}',
    'DTEND;VALUE=DATE:${_day(end)}',
    // BR-REM-02: 29 February falls on 28 February in other years. "The last
    // day of February" gives exactly that.
    if (yearly && feb29)
      'RRULE:FREQ=YEARLY;BYMONTH=2;BYMONTHDAY=-1'
    else if (yearly)
      'RRULE:FREQ=YEARLY',
    'SUMMARY:${escapeIcsText(e.title)}',
    'TRANSP:TRANSPARENT',
    'END:VEVENT',
  ];
}

bool _isLeap(int y) => (y % 4 == 0 && y % 100 != 0) || y % 400 == 0;

String _two(int n) => n.toString().padLeft(2, '0');

String _day(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}'
    '${_two(d.month)}${_two(d.day)}';

String _stamp(DateTime utc) =>
    '${_day(utc)}T${_two(utc.hour)}${_two(utc.minute)}${_two(utc.second)}Z';

/// RFC 5545 §3.3.11: `\` `;` `,` escaped, line breaks as `\n`.
String escapeIcsText(String text) => text
    .replaceAll(r'\', r'\\')
    .replaceAll(';', r'\;')
    .replaceAll(',', r'\,')
    .replaceAll('\r\n', r'\n')
    .replaceAll('\n', r'\n')
    .replaceAll('\r', r'\n');

/// RFC 5545 §3.1: lines longer than 75 octets continue on the next line,
/// which starts with a space. Never splits a UTF-8 character.
String foldIcsLine(String line) {
  const limit = 75;
  final out = StringBuffer();
  var octets = 0;
  for (final rune in line.runes) {
    final char = String.fromCharCode(rune);
    final size = utf8.encode(char).length;
    if (octets + size > limit) {
      out.write('\r\n ');
      octets = 1;
    }
    out.write(char);
    octets += size;
  }
  return out.toString();
}
