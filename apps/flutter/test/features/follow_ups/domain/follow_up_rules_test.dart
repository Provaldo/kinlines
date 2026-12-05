import 'package:circles/features/dates/domain/date_rules.dart';
import 'package:circles/features/dates/domain/important_date.dart';
import 'package:circles/features/follow_ups/domain/follow_up.dart';
import 'package:circles/features/follow_ups/domain/follow_up_rules.dart';
import 'package:flutter_test/flutter_test.dart';

final _today = DateTime.utc(2027, 3, 10);
var _seq = 0;

FollowUp _f(
  DateTime due, {
  FollowUpStatus status = FollowUpStatus.open,
  String person = 'p',
}) => FollowUp(
  id: 'f${_seq++}',
  personId: person,
  dueDate: due,
  status: status,
  createdAt: DateTime.utc(2027),
);

void main() {
  group('BR-FU-01 validation', () {
    test('today or later; topics trimmed, empty → null', () {
      expect(
        validateFollowUp(
          FollowUpDraft(dueDate: _today, topics: '   '),
          today: _today,
        ),
        FollowUpValidation.valid(FollowUpDraft(dueDate: _today)),
      );
      expect(
        validateFollowUp(
          FollowUpDraft(
            dueDate: _today.add(const Duration(days: 3)),
            topics: ' Ask about the exam ',
          ),
          today: _today,
        ),
        FollowUpValidation.valid(
          FollowUpDraft(
            dueDate: _today.add(const Duration(days: 3)),
            topics: 'Ask about the exam',
          ),
        ),
      );
    });

    test('a past day is rejected', () {
      expect(
        validateFollowUp(
          FollowUpDraft(dueDate: _today.subtract(const Duration(days: 1))),
          today: _today,
        ),
        const FollowUpValidation.invalid(FollowUpError.pastDay),
      );
    });

    test('an existing overdue follow-up may keep its day when edited', () {
      final past = _today.subtract(const Duration(days: 4));
      expect(
        validateFollowUp(
          FollowUpDraft(dueDate: past),
          today: _today,
          originalDueDate: past,
        ),
        isA<FollowUpValid>(),
      );
    });

    test('BR-REM-06 notify defaults to Yes', () {
      expect(FollowUpDraft(dueDate: _today).notify, isTrue);
    });
  });

  group('quick days', () {
    test('today, tomorrow, in a week', () {
      expect(quickDay(QuickDay.today, _today), _today);
      expect(quickDay(QuickDay.tomorrow, _today), DateTime.utc(2027, 3, 11));
      expect(quickDay(QuickDay.inAWeek, _today), DateTime.utc(2027, 3, 17));
    });
  });

  group('BR-FU-02 overdue', () {
    test('open and before today', () {
      expect(overdueDays(_f(DateTime.utc(2027, 3, 7)), _today), 3);
      expect(overdueDays(_f(_today), _today), 0);
      expect(overdueDays(_f(DateTime.utc(2027, 3, 12)), _today), 0);
      expect(
        overdueDays(
          _f(DateTime.utc(2027, 3, 7), status: FollowUpStatus.done),
          _today,
        ),
        0,
      );
    });
  });

  group('BR-REM-04 completing on contact', () {
    test('offers open follow-ups due today or earlier for that person', () {
      final overdue = _f(DateTime.utc(2027, 3));
      final due = _f(_today);
      final later = _f(DateTime.utc(2027, 3, 20));
      final done = _f(DateTime.utc(2027, 3, 2), status: FollowUpStatus.done);
      final other = _f(_today, person: 'x');
      expect(
        dueForCompletion([overdue, due, later, done, other], 'p', _today),
        unorderedEquals([overdue, due]),
      );
    });
  });

  group('BR-UP-01 agenda (Upcoming list)', () {
    test('from tomorrow (today and waiting are on Reach out), by day; '
        'follow-ups before dates on the same day, then by name', () {
      final dates = upcoming([
        for (final (id, person, day) in [
          ('d1', 'a', 10), // today: out
          ('d2', 'e', 12),
        ])
          (
            ImportantDate(
              id: id,
              personId: person,
              kind: DateKind.birthday,
              date: StoredDate(3, day),
            ),
            person == 'a' ? 'Ann' : 'Eve',
          ),
      ], _today);
      final entries = agenda(
        dates: dates,
        followUps: [
          (_f(DateTime.utc(2027, 3, 8)), 'Zoe'), // waiting: out
          (_f(_today), 'Cleo'), // today: out
          (_f(DateTime.utc(2027, 3, 12)), 'Dan'),
          (_f(DateTime.utc(2027, 3, 11)), 'Bob'),
          (_f(DateTime.utc(2027, 3, 20)), 'Gus'),
          (_f(DateTime.utc(2027, 5, 30)), 'Far'), // > 60 days: out
        ],
        today: _today,
      );
      expect(entries.map((e) => e.label), ['Bob', 'Dan', 'Eve', 'Gus']);
      expect(entries.map((e) => e.group), [
        AgendaGroup.thisWeek,
        AgendaGroup.thisWeek,
        AgendaGroup.thisWeek,
        AgendaGroup.later,
      ]);
    });
  });

  group('BR-FU-06 reschedule options', () {
    List<(RescheduleOption, int)> on(int d) => [
      for (final (o, day) in rescheduleOptions(DateTime.utc(2027, 3, d)))
        (o, day.day),
    ];

    test('Wednesday: tomorrow, Saturday, Monday', () {
      expect(on(10), [
        (RescheduleOption.tomorrow, 11),
        (RescheduleOption.weekend, 13),
        (RescheduleOption.nextWeek, 15),
      ]);
    });

    test('Friday: the weekend is tomorrow, so it is left out', () {
      expect(on(12), [
        (RescheduleOption.tomorrow, 13),
        (RescheduleOption.nextWeek, 15),
      ]);
    });

    test('Saturday: the weekend is Sunday = tomorrow, left out', () {
      expect(on(13), [
        (RescheduleOption.tomorrow, 14),
        (RescheduleOption.nextWeek, 15),
      ]);
    });

    test('Sunday: next Saturday; next week is tomorrow, left out', () {
      expect(on(14), [
        (RescheduleOption.tomorrow, 15),
        (RescheduleOption.weekend, 20),
      ]);
    });

    test('Monday: next week is the Monday after', () {
      expect(on(15), [
        (RescheduleOption.tomorrow, 16),
        (RescheduleOption.weekend, 20),
        (RescheduleOption.nextWeek, 22),
      ]);
    });
  });

  group('BR-FU-06 reschedule options', () {
    List<(RescheduleOption, int)> on(int d) => [
      for (final (o, day) in rescheduleOptions(DateTime.utc(2027, 3, d)))
        (o, day.day),
    ];

    test('Wednesday: tomorrow, Saturday, Monday', () {
      expect(on(10), [
        (RescheduleOption.tomorrow, 11),
        (RescheduleOption.weekend, 13),
        (RescheduleOption.nextWeek, 15),
      ]);
    });

    test('Friday: the weekend is tomorrow, so it is left out', () {
      expect(on(12), [
        (RescheduleOption.tomorrow, 13),
        (RescheduleOption.nextWeek, 15),
      ]);
    });

    test('Saturday: the weekend is Sunday = tomorrow, left out', () {
      expect(on(13), [
        (RescheduleOption.tomorrow, 14),
        (RescheduleOption.nextWeek, 15),
      ]);
    });

    test('Sunday: next Saturday; next week is tomorrow, left out', () {
      expect(on(14), [
        (RescheduleOption.tomorrow, 15),
        (RescheduleOption.weekend, 20),
      ]);
    });

    test('Monday: next week is the Monday after', () {
      expect(on(15), [
        (RescheduleOption.tomorrow, 16),
        (RescheduleOption.weekend, 20),
        (RescheduleOption.nextWeek, 22),
      ]);
    });
  });
}
