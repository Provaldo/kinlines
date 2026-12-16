import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/features/dates/domain/important_date.dart';
import 'package:kinlines/features/export/domain/icalendar.dart';

void main() {
  final stamp = DateTime.utc(2026, 12, 13, 9, 5, 7);

  String calendar(List<CalendarEvent> events, {int currentYear = 2026}) =>
      encodeCalendar(events, stamp: stamp, currentYear: currentYear);

  CalendarEvent event(
    String date, {
    String id = 'd1',
    String title = "Maria's birthday",
    Recurrence recurrence = Recurrence.yearly,
  }) => CalendarEvent(
    dateId: id,
    title: title,
    date: StoredDate.parse(date),
    recurrence: recurrence,
  );

  /// The unfolded lines of the first event.
  List<String> eventLines(String ics) {
    final lines = ics.replaceAll('\r\n ', '').split('\r\n');
    final start = lines.indexOf('BEGIN:VEVENT');
    return lines.sublist(start, lines.indexOf('END:VEVENT') + 1);
  }

  group('BR-EXPORT-02 calendar file', () {
    test('a calendar with CRLF lines', () {
      final ics = calendar([event('1990-03-14')]);
      expect(ics, startsWith('BEGIN:VCALENDAR\r\nVERSION:2.0\r\n'));
      expect(ics, endsWith('END:VCALENDAR\r\n'));
      expect(ics, contains('PRODID:-//Kinlines//Export//EN\r\n'));
      expect(ics.replaceAll('\r\n', ''), isNot(contains('\n')));
    });

    test('a yearly date is an all-day event repeating every year (AC4)', () {
      expect(eventLines(calendar([event('1990-03-14')])), [
        'BEGIN:VEVENT',
        'UID:d1@app.kinlines',
        'DTSTAMP:20261213T090507Z',
        'DTSTART;VALUE=DATE:19900314',
        'DTEND;VALUE=DATE:19900315',
        'RRULE:FREQ=YEARLY',
        "SUMMARY:Maria's birthday",
        'TRANSP:TRANSPARENT',
        'END:VEVENT',
      ]);
    });

    test('a date without a year starts in the current year (AC4)', () {
      final lines = eventLines(calendar([event('--12-31')]));
      expect(lines, contains('DTSTART;VALUE=DATE:20261231'));
      expect(lines, contains('DTEND;VALUE=DATE:20270101'));
      expect(lines, contains('RRULE:FREQ=YEARLY'));
    });

    test('a one-off date appears once (AC4)', () {
      final lines = eventLines(
        calendar([event('2027-06-01', recurrence: Recurrence.none)]),
      );
      expect(lines, contains('DTSTART;VALUE=DATE:20270601'));
      expect(lines.where((l) => l.startsWith('RRULE')), isEmpty);
    });

    test('29 February falls on 28 February in other years (AC4)', () {
      final known = eventLines(calendar([event('2000-02-29')]));
      expect(known, contains('DTSTART;VALUE=DATE:20000229'));
      expect(known, contains('RRULE:FREQ=YEARLY;BYMONTH=2;BYMONTHDAY=-1'));

      final unknown = eventLines(calendar([event('--02-29')]));
      expect(unknown, contains('DTSTART;VALUE=DATE:20260228'));
      expect(unknown, contains('DTEND;VALUE=DATE:20260301'));
      expect(unknown, contains('RRULE:FREQ=YEARLY;BYMONTH=2;BYMONTHDAY=-1'));

      final leap = eventLines(calendar([event('--02-29')], currentYear: 2028));
      expect(leap, contains('DTSTART;VALUE=DATE:20280229'));
    });

    test('the same date always gets the same UID (AC5)', () {
      final a = calendar([event('1990-03-14', id: 'abc')]);
      final b = calendar([event('1990-03-14', id: 'abc')]);
      expect(eventLines(a)[1], 'UID:abc@app.kinlines');
      expect(eventLines(a)[1], eventLines(b)[1]);
    });

    test('no alarms (AC12)', () {
      expect(calendar([event('1990-03-14')]), isNot(contains('VALARM')));
    });

    test('text is escaped', () {
      expect(escapeIcsText(r'a,b;c\d'), r'a\,b\;c\\d');
      expect(escapeIcsText('one\ntwo\r\nthree'), r'one\ntwo\nthree');
      final lines = eventLines(calendar([event('1990-03-14', title: 'x, y')]));
      expect(lines, contains(r'SUMMARY:x\, y'));
    });
  });

  group('line folding', () {
    test('lines over 75 octets continue with a space', () {
      final folded = foldIcsLine('S' * 160);
      final parts = folded.split('\r\n');
      expect(parts.map((p) => p.length), [75, 75, 12]);
      expect(parts.skip(1).every((p) => p.startsWith(' ')), isTrue);
      expect(folded.replaceAll('\r\n ', ''), 'S' * 160);
    });

    test('Greek text is folded by octets, never inside a character', () {
      final line = 'SUMMARY:${'Μαρία ' * 20}';
      final folded = foldIcsLine(line);
      for (final part in folded.split('\r\n')) {
        expect(utf8.encode(part).length, lessThanOrEqualTo(75));
      }
      expect(folded.replaceAll('\r\n ', ''), line);
    });

    test('short lines are left alone', () {
      expect(foldIcsLine('VERSION:2.0'), 'VERSION:2.0');
      expect(foldIcsLine('x' * 75), 'x' * 75);
    });
  });
}
