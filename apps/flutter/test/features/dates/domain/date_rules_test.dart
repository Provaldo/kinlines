import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/features/dates/domain/date_rules.dart';
import 'package:kinlines/features/dates/domain/important_date.dart';

DateTime _d(int y, int m, int d) => DateTime.utc(y, m, d);
var _seq = 0;

ImportantDate _date(
  StoredDate date, {
  DateKind kind = DateKind.birthday,
  Recurrence recurrence = Recurrence.yearly,
  String? label,
}) => ImportantDate(
  id: 'd${_seq++}',
  personId: 'p',
  kind: kind,
  label: label,
  date: date,
  recurrence: recurrence,
);

void main() {
  group('BR-DATE-01 storage format', () {
    test('round-trips with and without a year', () {
      expect(
        StoredDate.parse('1996-03-14'),
        const StoredDate(3, 14, year: 1996),
      );
      expect(StoredDate.parse('--03-14'), const StoredDate(3, 14));
      expect(const StoredDate(3, 14, year: 1996).storage, '1996-03-14');
      expect(const StoredDate(12, 5).storage, '--12-05');
    });

    test('rejects malformed strings', () {
      for (final bad in ['', '1996-3-14', '14/03/1996', '--13-01', '--00-10']) {
        expect(() => StoredDate.parse(bad), throwsFormatException, reason: bad);
      }
    });
  });

  group('BR-DATE-01/02 validation', () {
    DateValidation check(
      DateDraft d, [
      List<ImportantDate> existing = const [],
    ]) => validateDate(d, existing);

    test('day must exist in the month', () {
      expect(
        check(
          const DateDraft(kind: DateKind.anniversary, date: StoredDate(2, 30)),
        ),
        const DateValidation.invalid(DateError.invalidDay),
      );
      expect(
        check(
          const DateDraft(kind: DateKind.anniversary, date: StoredDate(4, 31)),
        ),
        const DateValidation.invalid(DateError.invalidDay),
      );
    });

    test('29 February: fine without a year or in a leap year', () {
      expect(
        check(
          const DateDraft(kind: DateKind.birthday, date: StoredDate(2, 29)),
        ),
        isA<DateValid>(),
      );
      expect(
        check(
          const DateDraft(
            kind: DateKind.birthday,
            date: StoredDate(2, 29, year: 2000),
          ),
        ),
        isA<DateValid>(),
      );
      expect(
        check(
          const DateDraft(
            kind: DateKind.birthday,
            date: StoredDate(2, 29, year: 1997),
          ),
        ),
        const DateValidation.invalid(DateError.invalidDay),
      );
    });

    test('custom dates need a label; label is trimmed', () {
      expect(
        check(
          const DateDraft(
            kind: DateKind.custom,
            label: '  ',
            date: StoredDate(6, 1),
          ),
        ),
        const DateValidation.invalid(DateError.labelRequired),
      );
      expect(
        check(
          const DateDraft(
            kind: DateKind.custom,
            label: ' Exam ',
            date: StoredDate(6, 1, year: 2027),
            recurrence: Recurrence.none,
          ),
        ),
        const DateValidation.valid(
          DateDraft(
            kind: DateKind.custom,
            label: 'Exam',
            date: StoredDate(6, 1, year: 2027),
            recurrence: Recurrence.none,
          ),
        ),
      );
    });

    test('a one-off date needs a year', () {
      expect(
        check(
          const DateDraft(
            kind: DateKind.custom,
            label: 'Exam',
            date: StoredDate(6, 1),
            recurrence: Recurrence.none,
          ),
        ),
        const DateValidation.invalid(DateError.yearRequired),
      );
    });

    test('only custom dates may be one-off; others are forced yearly', () {
      expect(
        check(
          const DateDraft(
            kind: DateKind.birthday,
            date: StoredDate(3, 14),
            recurrence: Recurrence.none,
          ),
        ),
        const DateValidation.valid(
          DateDraft(kind: DateKind.birthday, date: StoredDate(3, 14)),
        ),
      );
    });

    test('BR-DATE-02 at most one birthday per person', () {
      final existing = [_date(const StoredDate(3, 14))];
      expect(
        check(
          const DateDraft(kind: DateKind.birthday, date: StoredDate(5, 1)),
          existing,
        ),
        const DateValidation.invalid(DateError.secondBirthday),
      );
      expect(
        validateDate(
          const DateDraft(kind: DateKind.birthday, date: StoredDate(5, 1)),
          existing,
          editingId: existing.single.id,
        ),
        isA<DateValid>(),
      );
      expect(canAddBirthday(existing), isFalse);
      expect(canAddBirthday(const []), isTrue);
    });
  });

  group('BR-DATE-03 next occurrence', () {
    final today = _d(2027, 3, 1);

    test('yearly: later this year, today, or next year', () {
      expect(
        nextOccurrence(_date(const StoredDate(3, 14)), today),
        _d(2027, 3, 14),
      );
      expect(
        nextOccurrence(_date(const StoredDate(3, 1)), today),
        _d(2027, 3, 1),
      );
      expect(
        nextOccurrence(_date(const StoredDate(2, 28)), today),
        _d(2028, 2, 28),
      );
    });

    test('year boundary: December today, January date', () {
      expect(
        nextOccurrence(_date(const StoredDate(1, 5)), _d(2027, 12, 20)),
        _d(2028, 1, 5),
      );
    });

    test('BR-REM-02 29 February falls on 28 February in non-leap years', () {
      final feb29 = _date(const StoredDate(2, 29, year: 2000));
      expect(nextOccurrence(feb29, _d(2027, 1, 10)), _d(2027, 2, 28));
      expect(nextOccurrence(feb29, _d(2027, 3, 1)), _d(2028, 2, 29));
    });

    test('one-off: the date itself, or none once past', () {
      final exam = _date(
        const StoredDate(3, 20, year: 2027),
        kind: DateKind.custom,
        label: 'Exam',
        recurrence: Recurrence.none,
      );
      expect(nextOccurrence(exam, today), _d(2027, 3, 20));
      expect(nextOccurrence(exam, _d(2027, 3, 21)), isNull);
    });
  });

  group('BR-DATE-04 years', () {
    test('age / years together when the year is known', () {
      final bday = _date(const StoredDate(3, 14, year: 1996));
      expect(yearsOn(bday, _d(2027, 3, 14)), 31);
      expect(yearsOn(_date(const StoredDate(3, 14)), _d(2027, 3, 14)), isNull);
      expect(
        yearsOn(_date(const StoredDate(3, 14, year: 2030)), _d(2027, 3, 14)),
        isNull,
      );
    });
  });

  group('BR-DATE-05 upcoming', () {
    final today = _d(2027, 3, 1);

    test('next 60 days only, sorted by date then name, grouped', () {
      final items = upcoming([
        (_date(const StoredDate(3, 14, year: 1996)), 'Zoe'),
        (_date(const StoredDate(3, 14)), 'Ann'),
        (_date(const StoredDate(3, 1)), 'Bob'),
        (_date(const StoredDate(3, 5)), 'Cleo'),
        (_date(const StoredDate(4, 29)), 'Dan'), // day 59: in
        (_date(const StoredDate(4, 30)), 'Eve'), // day 60: out
        (_date(const StoredDate(2, 1)), 'Fay'), // next year: out
      ], today);

      expect(items.map((i) => i.label), ['Bob', 'Cleo', 'Ann', 'Zoe', 'Dan']);
      expect(items.map((i) => i.group), [
        UpcomingGroup.today,
        UpcomingGroup.thisWeek,
        UpcomingGroup.later,
        UpcomingGroup.later,
        UpcomingGroup.later,
      ]);
      expect(items[2].daysUntil, 13);
      expect(items[3].years, 31);
      expect(items[2].years, isNull);
    });

    test('a past one-off date is not upcoming', () {
      final items = upcoming([
        (
          _date(
            const StoredDate(2, 1, year: 2027),
            kind: DateKind.custom,
            label: 'Exam',
            recurrence: Recurrence.none,
          ),
          'Ann',
        ),
      ], today);
      expect(items, isEmpty);
    });
  });
}
