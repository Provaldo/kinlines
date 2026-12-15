import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/features/dates/domain/important_date.dart';
import 'package:kinlines/features/follow_ups/domain/follow_up.dart';
import 'package:kinlines/features/follow_ups/domain/follow_up_rules.dart';
import 'package:kinlines/features/upcoming/domain/upcoming.dart';

/// Wednesday 10 March 2027.
final _today = DateTime.utc(2027, 3, 10);
DateTime _d(int m, int d, [int y = 2027]) => DateTime.utc(y, m, d);

ImportantDate _date(
  String id,
  String person,
  DateKind kind,
  StoredDate date, {
  Recurrence recurrence = Recurrence.yearly,
}) => ImportantDate(
  id: id,
  personId: person,
  kind: kind,
  date: date,
  recurrence: recurrence,
);

FollowUp _f(
  String id,
  String person,
  DateTime due, {
  FollowUpStatus status = FollowUpStatus.open,
}) => FollowUp(
  id: id,
  personId: person,
  dueDate: due,
  status: status,
  createdAt: DateTime.utc(2027),
);

void main() {
  group('BR-UP-01 one row per person per day', () {
    test('a person with a reconnect and a birthday on the same day gets one '
        'row, reconnect first; order of rows kept', () {
      final entries = agenda(
        dates: const [],
        followUps: [
          (_f('f1', 'ann', _d(3, 12)), 'Ann'),
          (_f('f2', 'bob', _d(3, 11)), 'Bob'),
          (_f('f3', 'ann', _d(3, 12)), 'Ann'),
          (_f('f4', 'ann', _d(3, 13)), 'Ann'),
        ],
        today: _today,
      );
      final rows = agendaRows(entries);
      expect(rows.map((r) => (r.personId, r.daysUntil, r.entries.length)), [
        ('bob', 1, 1),
        ('ann', 2, 2),
        ('ann', 3, 1),
      ]);
    });
  });

  group('BR-UP-02 calendar month', () {
    final dates = [
      (_date('bday', 'ann', DateKind.birthday, const StoredDate(4, 2)), 'Ann'),
      (_date('leap', 'bob', DateKind.birthday, const StoredDate(2, 29)), 'Bob'),
      (_date('nd', 'cy', DateKind.nameDay, const StoredDate(3, 5)), 'Cy'),
      (
        _date(
          'once',
          'cy',
          DateKind.custom,
          const StoredDate(3, 20, year: 2027),
          recurrence: Recurrence.none,
        ),
        'Cy',
      ),
    ];

    test('this month: today on, past days empty; one-off and yearly dates '
        'and open reconnects on their day', () {
      final m = calendarMonth(
        month: _d(3, 1),
        dates: dates,
        followUps: [
          (_f('w', 'ann', _d(3, 8)), 'Ann'), // waiting: not shown
          (_f('t', 'ann', _today), 'Ann'),
          (_f('x', 'bob', _d(3, 20), status: FollowUpStatus.done), 'Bob'),
          (_f('y', 'bob', _d(3, 20)), 'Bob'),
        ],
        today: _today,
      );
      expect(m.keys.toSet(), {_today, _d(3, 20)});
      expect(m[_d(3, 20)]!.map((e) => e.label), ['Bob', 'Cy']);
      expect(m[_d(3, 5)], isNull, reason: 'name day already passed');
    });

    test('a later month repeats yearly dates; Feb 29 on the 28th in a '
        'common year', () {
      final april = calendarMonth(
        month: _d(4, 1),
        dates: dates,
        followUps: const [],
        today: _today,
      );
      expect(april.keys, [_d(4, 2)]);
      final feb = calendarMonth(
        month: _d(2, 1, 2028),
        dates: dates,
        followUps: const [],
        today: _today,
      );
      expect(feb.keys, [_d(2, 29, 2028)], reason: '2028 is a leap year');
      final feb29 = calendarMonth(
        month: _d(2, 1, 2029),
        dates: dates,
        followUps: const [],
        today: _today,
      );
      expect(feb29.keys, [_d(2, 28, 2029)]);
    });

    test('a past month is empty', () {
      expect(
        calendarMonth(
          month: _d(2, 1),
          dates: dates,
          followUps: [(_f('a', 'ann', _d(2, 3)), 'Ann')],
          today: _today,
        ),
        isEmpty,
      );
    });
  });

  group('BR-UP-03 dot kinds', () {
    test('reconnect, birthday, name day, other (anniversary, custom)', () {
      final m = calendarMonth(
        month: _d(3, 1),
        dates: [
          for (final (i, k) in DateKind.values.indexed)
            (_date('d$i', 'p', k, const StoredDate(3, 15)), 'P'),
        ],
        followUps: [(_f('f', 'p', _d(3, 15)), 'P')],
        today: _today,
      );
      expect(m[_d(3, 15)]!.map(dotKindOf).toSet(), DotKind.values.toSet());
      expect(m[_d(3, 15)]!.map(dotKindOf).first, DotKind.reconnect);
    });
  });
}
